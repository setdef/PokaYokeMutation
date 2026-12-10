# frozen_string_literal: true

require_relative("../../../../../support/child_run")
require_relative("../../../../../support/running_syntax")
require_relative("../../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/instrumenter/parsing/request"
require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_command"
require "pym/orchestrator/language_constructs/instrumenter/plain_red_rabbit"
require "pym/orchestrator/language_constructs/instrumenter/span"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # How a parse worker starts: without RubyGems and without the bundle's setup,
  # which cost most of a Ruby process's start, and still with the Prism that
  # this process loaded, which the project's bundle locks. Every Ruby process
  # of this suite's own runs inside the bundle.
  class ParsingWorkerCommandTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    PROBE = 'print(Prism::VERSION, " ", $LOADED_FEATURES.grep(%r{/prism\.rb\z}).first, " ", ' \
      'defined?(Gem).inspect, " ", defined?(Bundler).inspect)'
    private_constant(:PROBE)

    def test_a_worker_loads_the_prism_that_this_process_loaded_with_neither_rubygems_nor_the_bundle
      command = Instrumenter::Parsing::WorkerCommand.build(RunningSyntax::SYNTAX)
      probe = [*command.take_while { |word| word != "-e" }, "-e", PROBE]
      loaded = $LOADED_FEATURES.grep(%r{/prism\.rb\z}).first
      output, = ChildRun.capture3(*probe)

      assert_equal("#{Prism::VERSION} #{loaded} nil nil", output)
    end

    def test_a_worker_started_with_the_command_serves_its_input_and_ends_when_it_ends
      _, _, status = ChildRun.capture3(*Instrumenter::Parsing::WorkerCommand.build(RunningSyntax::SYNTAX))

      assert_predicate(status, :success?)
    end

    def test_a_worker_is_given_the_words_of_the_syntax_it_parses_with
      syntax = SharedKernel::LanguageConstructs::Syntax.new(ruby_version: "3.3.7", script: :partial)

      assert_equal(["--", "3.3.7", "partial"], Instrumenter::Parsing::WorkerCommand.build(syntax).last(3))
    end

    # The worker answers a line of one plain red rabbit, a layout's yield in
    # place of nil, with whether it parses.
    def test_a_worker_started_for_partial_scripts_parses_its_plain_red_rabbits_as_partial_scripts
      request = [Instrumenter::Parsing::Request.source("nil;\n"), Instrumenter::Parsing::Request.plains([yielding])]
      lines = request.map { |line| "#{line}\n" }
      answers = %i[whole partial].map do |script|
        command = Instrumenter::Parsing::WorkerCommand.build(RunningSyntax::SYNTAX.with(script:))
        ChildRun.capture3(*command, stdin_data: lines.join).first
      end

      assert_equal(%W[0\n 1\n], answers)
    end

    def yielding
      red_rabbit = SharedKernel::Verification::RedRabbit.new(
        id: 1, file: "a.erb", construct_name: "Case", start_offset: 0, end_offset: 3, replacement: "yield"
      )
      node = Instrumenter::Span.new(start_offset: 0, end_offset: 3)
      Instrumenter::PlainRedRabbit.new(red_rabbit:, bodies: [], node:)
    end

    class LoadPath
      def initialize(paths)
        @paths = paths
      end

      def resolve_feature_path(feature)
        path = @paths[feature.to_sym]
        path && [:rb, path]
      end
    end
    private_constant(:LoadPath)

    def folders(paths, loaded)
      command = Instrumenter::Parsing::WorkerCommand.build(RunningSyntax::SYNTAX, LoadPath.new(paths), loaded)
      command.each_cons(2).filter_map { |flag, folder| folder if flag == "-I" }
    end

    def test_a_prism_built_at_install_time_adds_the_folder_its_loaded_library_came_from
      paths = { prism: "/gems/prism/lib/prism.rb", "prism/prism": "/extensions/prism/prism/prism.so" }

      assert_equal(%w[/gems/prism/lib /extensions/prism], folders(paths, paths.values))
    end

    def test_a_library_that_this_process_never_loaded_adds_no_folder
      paths = { prism: "/gems/prism/lib/prism.rb", "prism/prism": "/ruby/archdir/prism/prism.so" }

      assert_equal(%w[/gems/prism/lib], folders(paths, [paths[:prism]]))
    end

    def test_a_precompiled_prism_with_no_library_on_the_load_path_adds_only_the_folder_of_its_code
      assert_equal(%w[/gems/prism/lib], folders({ prism: "/gems/prism/lib/prism.rb" }, ["/gems/prism/lib/prism.rb"]))
    end

    def test_with_no_prism_on_the_load_path_it_raises_rather_than_start_a_worker_with_another_prism
      assert_raises(Instrumenter::Error) { folders({}, []) }
    end
  end
end
