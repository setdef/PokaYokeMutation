# frozen_string_literal: true

require_relative("../../../support/report_building")

class MutationReportRedRabbitsTest < Minitest::Test
  parallelize_me!

  include ReportBuilding

  def test_validates_against_the_report_schema
    assert_valid_report(JSON.parse(report_json { [Run.falsely_accepted, Run.rejected, Run.no_controls] }))
  end

  def test_gives_the_total_mutation_score_of_its_red_rabbits
    Sample.create do |root|
      scores = [
        [Run.falsely_accepted, Run.rejected, Run.no_controls],
        [Run.falsely_accepted.with(status: "Ignored")],
        [],
].map do |results|
        build(root, results).mutation_score
      end

      assert_equal([1.fdiv(3) * 100, nil, nil], scores)
    end
  end

  def test_validates_when_the_run_found_no_red_rabbits
    assert_valid_report(JSON.parse(report_json))
  end

  def test_holds_each_file_in_scope_with_its_language_and_its_source
    files = report { [Run.falsely_accepted] }[:files]

    assert_equal(
      { Sample::SOURCE_FILE.to_sym => { language: "ruby", source: Sample::SOURCE } },
      files.transform_values { |file| file.except(:mutants) }
    )
  end

  def test_names_an_erb_template_as_erb
    Sample.create do |root|
      File.binwrite(File.join(root, "app.html.erb"), "<%= 1 + 1 %>\n")

      assert_equal("erb", report_of_one_red_rabbit(root, "app.html.erb", 7)[:files]["app.html.erb"][:language])
    end
  end

  def test_holds_every_field_of_a_red_rabbit_falsely_accepted
    red_rabbit = red_rabbits_of(report { [Run.falsely_accepted] }).first
    where = { id: "1", mutatorName: "EqualityOperator", replacement: ">= 100", location: red_rabbit[:location] }
    outcome = { status: "Survived", coveredBy: [Sample::LABEL_TEST], testsCompleted: 1, duration: 4.5, static: false }

    assert_equal(where.merge(outcome), red_rabbit)
  end

  def test_holds_the_description_of_a_red_rabbit_that_has_one
    described = Run.falsely_accepted.red_rabbit.with(description: "Quantifier \"+\" was removed at offset 2.")
    red_rabbit = red_rabbits_of(report { [Run.falsely_accepted.with(red_rabbit: described)] }).first

    assert_equal("Quantifier \"+\" was removed at offset 2.", red_rabbit[:description])
  end

  def test_validates_against_the_report_schema_with_a_description
    described = Run.falsely_accepted.red_rabbit.with(description: "Anchor \"^\" was removed at offset 0.")

    assert_valid_report(JSON.parse(report_json { [Run.falsely_accepted.with(red_rabbit: described)] }))
  end

  def test_leaves_out_the_description_of_a_red_rabbit_that_has_none
    refute_includes(red_rabbits_of(report { [Run.falsely_accepted] }).first, :description)
  end

  def test_holds_every_field_of_a_rejected_red_rabbit_with_its_reason_and_rejecter
    red_rabbit = red_rabbits_of(report { [Run.rejected] }).first

    assert_equal(
      ["Killed", "Expected 4, got 1", [Sample::RATE_TEST], [Sample::RATE_TEST]],
      red_rabbit.values_at(:status, :statusReason, :killedBy, :coveredBy)
    )
  end

  def test_leaves_out_what_a_red_rabbit_that_did_not_run_has_no_value_for
    red_rabbit = red_rabbits_of(report { [Run.no_controls] }).first

    assert_equal(%i[id location mutatorName replacement static status], red_rabbit.keys.sort)
  end

  def test_counts_columns_in_utf16_code_units_so_text_before_a_red_rabbit_does_not_shift_it
    before = Sample::SOURCE.lines[1].split(">").first
    start = red_rabbits_of(report { [Run.falsely_accepted] }).first[:location][:start]

    assert_equal({ line: 2, column: (before.encode("UTF-16LE").bytesize / 2) + 1 }, start)
  end

  def test_the_sample_line_has_text_that_utf16_counts_twice
    before = Sample::SOURCE.lines[1].split(">").first

    refute_equal(before.length, before.encode("UTF-16LE").bytesize / 2)
  end

  def test_ends_the_location_after_the_replaced_text
    location = red_rabbits_of(report { [Run.falsely_accepted] }).first[:location]

    assert_equal(5, location[:end][:column] - location[:start][:column])
  end

  def test_holds_the_red_rabbits_of_a_file_in_the_order_given
    red_rabbits = red_rabbits_of(report { [Run.rejected(id: 9), Run.falsely_accepted] })

    assert_equal(%w[9 1], red_rabbits.map { |red_rabbit| red_rabbit[:id] })
  end

  def test_fails_loudly_when_a_file_in_scope_is_missing
    Sample.create do |root|
      File.delete(File.join(root, Sample::SOURCE_FILE))

      assert_raises(Errno::ENOENT) { build(root, [Run.falsely_accepted]).to_h }
    end
  end

  def test_reports_a_source_file_that_is_not_valid_utf8_with_the_bytes_replaced
    Sample.create do |root|
      File.binwrite(File.join(root, Sample::SOURCE_FILE), "x = \"\xFF\" + 1\n")

      assert_valid_report(JSON.parse(JSON.generate(report_of_one_red_rabbit(root, Sample::SOURCE_FILE, 11))))
    end
  end
end
