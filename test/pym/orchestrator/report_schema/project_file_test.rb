# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/report_schema/project_file"

module PokaYokeMutation
  class ProjectFileTest < Minitest::Test
    parallelize_me!

    BROKEN = "lib/caf\xE9.rb".b
    private_constant(:BROKEN)

    def test_the_name_keeps_its_bytes_and_is_shown_with_an_escape
      file = Orchestrator::ReportSchema::ProjectFile.new(BROKEN, "x = 1\n")

      assert_equal([BROKEN, 'lib/caf\xE9.rb'], [file.name, file.display_name])
    end

    def test_the_source_is_the_text_with_each_byte_that_is_not_utf8_replaced
      file = Orchestrator::ReportSchema::ProjectFile.new("lib/a.rb", "x = \"\xFF\"\n".dup.force_encoding(Encoding::UTF_8))

      assert_equal("x = \"�\"\n", file.source)
    end

    def test_the_language_is_erb_for_a_file_that_ends_in_erb_whatever_the_case_and_ruby_for_any_other
      languages = %w[a.erb a.ERB a.rb a.html.erb].map { |name| Orchestrator::ReportSchema::ProjectFile.new(name, "").language }

      assert_equal(%w[erb erb ruby erb], languages)
    end

    def test_the_location_is_in_the_text_it_was_given
      file = Orchestrator::ReportSchema::ProjectFile.new("lib/a.rb", "a = 1\nb = 2\n")

      assert_equal([2, 1], [file.location(6, 7).start.line, file.location(6, 7).start.column])
    end
  end
end
