# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/report_schema/discovered_red_rabbit"
require "pym/shared_kernel/verification/location"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # Checks where a red rabbit's document says the red rabbit is, and what it replaces.
  class DiscoveredRedRabbitTest < Minitest::Test
    Location = SharedKernel::Verification::Location
    Position = SharedKernel::Verification::Position
    private_constant(:Location, :Position)

    parallelize_me!

    LOCATION = Location.new(Position.new(3, 5), Position.new(3, 11))
    SAMPLE = SharedKernel::Verification::RedRabbit.new(
      id: 7,
      file: "lib/cart.rb",
      construct_name: "EqualityOperator",
      start_offset: 0,
      end_offset: 1,
      replacement: "a != b"
    )
    private_constant(:LOCATION, :SAMPLE)

    def document(description)
      red_rabbit = SAMPLE.with(description:)
      Orchestrator::ReportSchema::DiscoveredRedRabbit.new(red_rabbit, LOCATION).to_h
    end

    def test_it_gives_the_id_as_text_the_language_construct_the_replacement_and_the_location
      assert_equal(
        {
          id: "7",
          mutatorName: "EqualityOperator",
          replacement: "a != b",
          location: { start: { line: 3, column: 5 }, end: { line: 3, column: 11 } },
        },
        document(nil)
      )
    end

    def test_it_gives_the_description_when_the_red_rabbit_has_one
      assert_equal("Replaced == with !=", document("Replaced == with !=")[:description])
    end
  end
end
