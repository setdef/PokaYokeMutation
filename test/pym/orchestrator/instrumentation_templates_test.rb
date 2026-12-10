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

    def test_an_erb_template_stops_the_run_before_any_file_is_instrumented
      write("app/views/cart.html.erb", "<%= 1 + 2 %>\n")

      error = assert_raises(SharedKernel::Generic::UnsupportedError) { instrumented(%w[lib/cart.rb app/views/cart.html.erb]) }

      assert_equal(
        "pym doesn't make red rabbits from ERB templates, and a scope pattern matches app/views/cart.html.erb. " \
          "Leave templates out with a pattern such as \"!**/*.[eE][rR][bB]\".",
        error.message
      )
    end

    def test_the_pattern_that_the_error_suggests_leaves_out_a_template_in_any_letter_case
      paths = %w[lib/a.ERB lib/b.Erb lib/c.erb]
      paths.each { |path| write(path, "") }
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { instrumented(paths) }
      suggested = error.message[/"(![^"]+)"/, 1]

      assert_empty(Orchestrator::Scope::Files.new(@root, ["lib/*.[eE][rR][bB]", suggested]).to_a)
    end
  end
end
