# frozen_string_literal: true

require_relative("../../support/instrumentation_project")
require_relative("../../test_helper")
require "pym/orchestrator/scope/default"
require "pym/orchestrator/scope/files"

module PokaYokeMutation
  # Checks what the stages that parse each file, find its red rabbits, and
  # instrument it do with an ERB template.
  class InstrumentationTemplatesTest < Minitest::Test
    include InstrumentationProject

    parallelize_me!

    REFUSAL = <<~MESSAGE.chomp
      pym can't make red rabbits from ERB templates on Windows, and app/views/cart.html.erb is in scope.
      Leave templates out with "!**/*.[eE][rR][bB]" as the last pattern of scope. If your configuration file doesn't set scope, add this line to it:
      scope "lib/**/*.rb" "app/**/*.rb" "!**/test/**/*" "!**/spec/**/*" "!**/*_test.rb" "!**/*_spec.rb"
    MESSAGE
    private_constant(:REFUSAL)

    def test_on_windows_an_erb_template_stops_the_run_before_any_file_is_instrumented_and_says_why
      write("app/views/cart.html.erb", "<%= 1 + 2 %>\n")
      templates = Orchestrator::Instrumentation::TEMPLATES[true].new

      error = assert_raises(SharedKernel::Generic::UnsupportedError) do
        instrumented(%w[lib/cart.rb app/views/cart.html.erb], templates:)
      end

      assert_equal(REFUSAL, error.message)
    end

    def test_elsewhere_herb_finds_an_erb_templates_tags
      assert_equal(Orchestrator::Instrumentation::HerbTemplates, Orchestrator::Instrumentation::TEMPLATES[false])
    end

    def test_the_pattern_that_the_error_suggests_leaves_out_a_template_in_any_letter_case
      paths = %w[lib/a.ERB lib/b.Erb lib/c.erb]
      paths.each { |path| write(path, "") }
      templates = Orchestrator::Instrumentation::TEMPLATES[true].new
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { instrumented(paths, templates:) }
      suggested = error.message[/"(![^"]+)"/, 1]

      assert_empty(Orchestrator::Scope::Files.new(@root, ["lib/*.[eE][rR][bB]", suggested]).to_a)
    end

    def test_the_scope_that_the_error_advises_selects_what_the_default_scope_selects_without_templates
      templates = %w[app/v.html.erb lib/w.ERB]
      (%w[lib/a.rb lib/a_test.rb lib/a_spec.rb lib/test/b.rb lib/spec/b.rb app/c.rb app/test/d.rb] + templates)
        .each { |path| write(path, "") }
      by_default = Orchestrator::Scope::Files.new(@root, Orchestrator::Scope::Default::PATTERNS).to_a

      assert_equal(by_default - templates, Orchestrator::Scope::Files.new(@root, advised_scope).to_a)
    end

    private def advised_scope
      error = assert_raises(SharedKernel::Generic::UnsupportedError) do
        instrumented(%w[lib/w.ERB], templates: Orchestrator::Instrumentation::TEMPLATES[true].new)
      end
      error.message[/^scope (.+)\z/, 1].scan(/"([^"]+)"/).flatten
    end
  end
end
