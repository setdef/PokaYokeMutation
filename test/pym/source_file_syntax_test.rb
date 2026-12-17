# frozen_string_literal: true

require_relative("../support/silent_policy")
require_relative("../test_helper")
require "pym/orchestrator/instrumentation/making"
require "pym/orchestrator/instrumentation/pools"
require "pym/orchestrator/instrumentation/source_file"
require "pym/orchestrator/language_constructs/error_simulator"
require "pym/orchestrator/language_constructs/source_code/unparsable"
require "tmpdir"

module PokaYokeMutation
  # Checks what a run does with a project file that doesn't parse.
  class SourceFileSyntaxTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    SourceCode = Orchestrator::LanguageConstructs::SourceCode
    private_constant(:ErrorSimulator, :SourceCode)

    parallelize_me!

    def instrumented(source, ruby_version = RUBY_VERSION)
      Dir.mktmpdir("pym-source-file-") do |root|
        File.binwrite(File.join(root, "broken.rb"), source)
        file = Orchestrator::Instrumentation::SourceFile.new(root, "broken.rb")
        pools = Orchestrator::Instrumentation::Pools.new(1, SharedKernel::LanguageConstructs::Syntax.new(ruby_version:))
        policy = SilentPolicy.of
        making = Orchestrator::Instrumentation::Making.new(simulated_errors: ErrorSimulator::ALL, policy:)
        pools.open { file.instrumented(pools, making, 1) }
      end
    end

    def test_a_file_that_does_not_parse_is_the_projects_to_fix_and_names_the_file_and_the_line_of_its_first_error
      error = assert_raises(SourceCode::Unparsable) { instrumented("a = 1\nb = (2 +\n") }

      assert_includes(error.message, "broken.rb as Ruby #{RUBY_VERSION}: unexpected end-of-input")
      assert_includes(error.message, ", on line 2. ")
    end

    def test_the_message_says_what_to_do_about_it
      error = assert_raises(SourceCode::Unparsable) { instrumented("def\n") }

      assert_includes(error.message, "Fix the file, or leave it out of scope with a pattern that starts with \"!\".")
    end

    # An assignment to an index with a keyword argument parses as Ruby 3.3 and
    # not as Ruby 3.4 or later.
    def test_the_file_is_parsed_as_the_ruby_it_is_given_and_the_message_names_that_ruby
      instrumented("a[k: 1] = 2\n", "3.3.7")
      error = assert_raises(SourceCode::Unparsable) { instrumented("a[k: 1] = 2\n", "3.4.1") }

      assert_includes(error.message, "broken.rb as Ruby 3.4.1: ")
    end

    def test_a_ruby_whose_syntax_prism_does_not_know_stops_the_run_rather_than_parse_as_another_ruby
      error = assert_raises(SharedKernel::LanguageConstructs::UnknownSyntaxError) { instrumented("p 1\n", "9.9.9") }

      assert_equal(
        "pym parses your files with Prism #{Prism::VERSION}, which can't parse the syntax of Ruby 9.9.9. " \
          "Run your poka-yokes on Ruby 3.3 to 4.1, " \
          "or install a release of pym whose Prism parses the syntax of Ruby 9.9.9.",
        error.message
      )
    end

    def test_only_the_first_error_is_given
      error = assert_raises(SourceCode::Unparsable) { instrumented("def\nend end end\n") }

      assert_equal(1, error.message.scan(", on line").size)
    end
  end
end
