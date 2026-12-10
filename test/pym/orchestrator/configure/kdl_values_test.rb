# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/origin"

module PokaYokeMutation
  # Checks how a message shows a value from a KDL file: as KDL 2 writes it,
  # where a flag's value shows as Ruby writes it.
  class ConfigureKdlValuesTest < Minitest::Test
    parallelize_me!

    def test_shows_kdl_2_keywords_for_true_false_null_and_the_floats_that_arent_numbers
      shown = [true, false, nil, Float::NAN, Float::INFINITY, -Float::INFINITY].map { |value| kdl(value) }

      assert_equal(%w[#true #false #null #nan #inf #-inf], shown)
    end

    def test_shows_a_string_in_quotes_and_a_number_as_it_is
      assert_equal([%("lib/**/*.rb"), "42", "1.5"], ["lib/**/*.rb", 42, 1.5].map { |value| kdl(value) })
    end

    def test_shows_a_list_as_its_values_with_a_space_between
      assert_equal(%("lib" 3 #null), kdl(["lib", 3, nil]))
    end

    def test_a_flag_shows_a_value_as_ruby_writes_it
      assert_equal("true", Orchestrator::Configure::Origin.flags.show(true))
    end

    private def kdl(value)
      Orchestrator::Configure::Origin.kdl("config.kdl").show(value)
    end
  end
end
