# frozen_string_literal: true

require_relative("../../../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/log"
require "pym/orchestrator/scope/files"
require "pym/orchestrator/scope/templates/left_out"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Checks what a verification does with the ERB templates that the default
  # `scope` patterns match, and with the ones that a pattern of the user's
  # matches.
  class ScopeTemplatesLeftOutTest < Minitest::Test
    parallelize_me!

    DEFAULT = %w[lib/**/*.rb lib/**/*.erb !**/*_test.rb].freeze
    private_constant(:DEFAULT)

    def setup
      @root = Dir.mktmpdir("pym-templates-")
      %w[lib/a.rb lib/views/show.html.erb lib/views/index.html.erb lib/a_test.rb].each { |path| write(path) }
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def write(path)
      FileUtils.mkdir_p(File.dirname(File.join(@root, path)))
      File.write(File.join(@root, path), "")
    end

    def left_out(scope: DEFAULT, given: [], stderr: StringIO.new, level: "info")
      config = Orchestrator::Configure::Config.new(scope:, test_runner: "minitest", given:)
      Orchestrator::Scope::Templates::LeftOut.new(config, @root).config(Orchestrator::Log.new(stderr, level))
    end

    def selected(config)
      Orchestrator::Scope::Files.new(@root, config.scope).to_a
    end

    def test_the_templates_that_only_the_default_matches_are_left_out_and_the_ruby_files_stay
      assert_equal(%w[lib/a.rb], selected(left_out))
    end

    def test_one_warning_on_standard_error_says_how_many_and_why
      stderr = StringIO.new
      left_out(stderr:)

      assert_equal(
        "Warning: pym leaves out 2 ERB templates, which the default scope patterns match, because " \
          "it doesn't make red rabbits from ERB templates. Name the files you want in scope, as in " \
          "--scope \"lib/**/*.rb\", to choose your own.\n",
        stderr.string
      )
    end

    def test_the_warning_is_a_log_message_at_warn_so_error_and_above_leave_it_out
      written = %w[warn error].map do |level|
        stderr = StringIO.new
        left_out(stderr:, level:)
        stderr.string.empty?
      end

      assert_equal([false, true], written)
    end

    def test_one_template_is_counted_in_the_singular
      FileUtils.rm(File.join(@root, "lib/views/index.html.erb"))
      stderr = StringIO.new
      left_out(stderr:)

      assert_includes(stderr.string, "leaves out 1 ERB template, which the default scope patterns match, because")
    end

    def test_a_default_that_matches_no_template_gives_no_warning_and_the_same_config
      FileUtils.rm_rf(File.join(@root, "lib/views"))
      stderr = StringIO.new

      unchanged = Orchestrator::Configure::Config.new(scope: DEFAULT, test_runner: "minitest")

      assert_equal([unchanged, ""], [left_out(stderr:), stderr.string])
    end

    def test_a_template_that_a_pattern_of_the_users_matches_is_left_in_for_the_run_to_refuse
      stderr = StringIO.new
      config = left_out(scope: %w[lib/**/*.erb], given: [:scope], stderr:)

      assert_equal([%w[lib/**/*.erb], ""], [config.scope, stderr.string])
    end

    # The patterns match in every letter case, so the test doesn't rely on a
    # file system that folds case.
    def test_a_template_whose_extension_has_capitals_is_counted_and_left_out
      %w[lib/c.ERB lib/d.Erb].each { |path| write(path) }
      stderr = StringIO.new
      config = left_out(scope: %w[lib/*.rb lib/*.[eE][rR][bB] !**/*_test.rb], stderr:)

      assert_equal([%w[lib/a.rb], true], [selected(config), stderr.string.include?("leaves out 2 ERB templates")])
    end
  end
end
