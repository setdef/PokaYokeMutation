# frozen_string_literal: true

require_relative("../../support/suites_ruby")
require_relative("../../test_helper")
require "minitest/mock"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/instrumentation"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"

module PokaYokeMutation
  # Checks the stages that instrument a file whose name holds bytes that aren't
  # valid UTF-8, as a name on Linux may. Only Linux can make such a file, so
  # File.binread gives its source.
  #
  # This class runs serially because its tests replace `File.binread`, which every thread shares.
  class InstrumentationBytesTest < Minitest::Test
    BROKEN = "lib/caf\xE9.rb".b
    SOURCE = -> (_path) { +"def on = true\n" }
    private_constant(:BROKEN, :SOURCE)

    def instrumented(root, paths)
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1)
      simulated_errors = [Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::BooleanLiteral]
      project = SharedKernel::Verification::Project.new(root:, ruby: SuitesRuby::RUBY)
      instrumentation = Orchestrator::Instrumentation.new(project, config, simulated_errors, log: Orchestrator::Log.new(StringIO.new))
      File.stub(:binread, SOURCE) { instrumentation.call(paths) }
    end

    def test_a_file_is_found_by_its_absolute_path_as_bytes_whatever_the_letters_of_the_root
      result = instrumented("/rööt", [BROKEN])

      assert_equal(["#{File.absolute_path('/rööt')}/".b + BROKEN], result.cached.sources.keys.map(&:b))
    end

    def test_each_red_rabbit_of_such_a_file_names_it_by_the_bytes_of_its_path_from_the_root
      result = instrumented("/rööt", [BROKEN])

      assert_equal(Set[BROKEN], result.red_rabbits.to_set { |red_rabbit| red_rabbit.file.b })
    end

    # A name that is valid UTF-8 stays the string it always was, so the key that
    # finds it is an ordinary UTF-8 string, whatever the letters of the root.
    def test_a_file_whose_name_is_valid_utf8_is_found_by_a_utf8_absolute_path_under_a_root_with_a_letter_outside_ascii
      sources = instrumented("/rööt", ["lib/café.rb"]).cached.sources
      absolute = File.absolute_path("lib/café.rb", "/rööt")

      assert_equal([[absolute], [Encoding::UTF_8]], [sources.keys, sources.keys.map(&:encoding)])
      assert_includes(sources, absolute)
    end
  end
end
