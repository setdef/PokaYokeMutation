# frozen_string_literal: true

require_relative("../../../support/report_building")

module PokaYokeMutation
  class MutationReportTestsTest < Minitest::Test
    PokaYoke = SharedKernel::Verification::PokaYoke
    private_constant(:PokaYoke)

    parallelize_me!

    include ReportBuilding

    def test_holds_the_schema_version_the_thresholds_and_the_framework
      document = report(zone_yellow: 10, zone_red: 30) { [Run.falsely_accepted] }

      assert_equal(
        ["1.0", { high: 90, low: 70 }, { name: "Poka-Yoke Mutation", version: PokaYokeMutation::VERSION }],
        document.values_at(:schemaVersion, :thresholds, :framework)
      )
    end

    def test_holds_each_poka_yoke_under_its_file_with_its_source
      file = report { [Run.falsely_accepted] }[:testFiles][Sample::TEST_FILE.to_sym]

      assert_equal(
        [Sample.test_source, [Sample::LABEL_TEST, Sample::RATE_TEST], %w[test_label test_rate]],
        [file[:source], file[:tests].map { |each| each[:id] }, file[:tests].map { |each| each[:name] }]
      )
    end

    def test_gives_each_poka_yoke_its_start_and_end
      poka_yokes = report { [Run.falsely_accepted] }[:testFiles][Sample::TEST_FILE.to_sym][:tests]

      assert_equal(
        [
          { start: { line: 2, column: 3 }, end: { line: 2, column: 30 } },
          { start: { line: 3, column: 3 }, end: { line: 3, column: 30 } },
        ],
        poka_yokes.map { |poka_yoke| poka_yoke[:location] }
      )
    end

    def test_leaves_out_the_location_of_a_poka_yoke_that_has_none
      poka_yoke = PokaYoke.new(id: Sample::LABEL_TEST, name: "test_label", file: Sample::TEST_FILE, location: nil)
      poka_yokes = report(poka_yokes: [poka_yoke]) { [Run.falsely_accepted] }[:testFiles][Sample::TEST_FILE.to_sym][:tests]

      assert_equal([%i[id name]], poka_yokes.map { |definition| definition.keys.sort })
    end

    def test_holds_the_poka_yokes_that_have_no_file_under_an_empty_name_and_without_a_source
      anonymous = PokaYoke.new(id: Sample::LABEL_TEST, name: "test_label", file: nil, location: nil)

      assert_equal(
        { "": { tests: [{ id: Sample::LABEL_TEST, name: "test_label" }] } },
        report(poka_yokes: [anonymous]) { [Run.falsely_accepted] }[:testFiles]
      )
    end
  end
end
