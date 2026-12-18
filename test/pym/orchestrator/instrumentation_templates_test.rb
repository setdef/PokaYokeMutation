# frozen_string_literal: true

require_relative("../../support/instrumentation_project")
require_relative("../../test_helper")
require "pym/orchestrator/scope/files"

module PokaYokeMutation
  # Checks what the stages that parse each file, find its red rabbits, and
  # instrument it do with an ERB template.
  class InstrumentationTemplatesTest < Minitest::Test
    include InstrumentationProject

    parallelize_me!

    REFUSAL = "pym can't make red rabbits from ERB templates on Windows, where Herb, which finds their tags, " \
      "doesn't install, and app/views/cart.html.erb is in scope. Leave templates out with a pattern such as " \
      "\"!**/*.[eE][rR][bB]\" after your other scope patterns, as in " \
      "--scope \"lib/**/*.rb\" \"app/**/*.rb\" \"!**/*.[eE][rR][bB]\"."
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
  end
end
