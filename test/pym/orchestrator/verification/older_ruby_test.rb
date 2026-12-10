# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "stringio"

module PokaYokeMutation
  # Checks that a verification whose poka-yokes run on Ruby 3.3 or 3.4 says so
  # once, whatever the log level, and that one on a supported Ruby doesn't.
  class VerificationOlderRubyTest < Minitest::Test
    parallelize_me!

    include PipelineRun
    include SampleValues

    NOTICE = "Poka-Yoke Mutation doesn't support Ruby 3.4.13, the Ruby that runs your poka-yokes. " \
      "Problems found on Ruby 3.3 and 3.4 are listed at " \
      "https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/supported-rubies-and-systems.md" \
      "#known-problems-on-ruby-33-and-34\n"
    private_constant(:NOTICE)

    def project_on(version)
      ruby = SharedKernel::Verification::Project::Ruby.new(path: RbConfig.ruby, version:)
      SharedKernel::Verification::Project.new(root: @root, ruby:)
    end

    def written(version, level: "off")
      stream = StringIO.new
      verification(Isolations.new(found:), log: Orchestrator::Log.new(stream, level), project: project_on(version))
        .call(config)
      stream.string
    end

    def test_a_verification_on_ruby_3_4_says_so_once_even_with_the_log_off
      assert_equal(NOTICE, written("3.4.13"))
    end

    def test_a_verification_on_ruby_3_3_names_that_ruby
      assert_includes(written("3.3.11"), "doesn't support Ruby 3.3.11,")
    end

    def test_the_notice_comes_before_anything_else_the_verification_writes
      assert_equal(NOTICE, written("3.4.13", level: "info").lines.first)
    end

    def test_a_verification_on_ruby_4_0_says_nothing_about_its_ruby
      refute_includes(written("4.0.10", level: "info"), "doesn't support")
    end

    # A later Ruby has a later version number, and a first number of 10 is
    # later than 4 although "10" sorts before "4" as text.
    def test_a_first_number_of_ten_is_not_older_than_four
      stream = StringIO.new
      Orchestrator::Verification::OlderRuby.notify("10.0.0", Orchestrator::Log.new(stream))

      assert_empty(stream.string)
    end

    def test_finding_the_red_rabbits_without_a_verification_says_nothing_about_the_ruby
      stream = StringIO.new
      verification(Isolations.new(found:), log: Orchestrator::Log.new(stream, "off"), project: project_on("3.4.13"))
        .discover(config)

      assert_empty(stream.string)
    end
  end
end
