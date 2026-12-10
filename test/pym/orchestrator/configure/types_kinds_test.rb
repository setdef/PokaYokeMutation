# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/types"

module PokaYokeMutation
  # Checks what the kind of each option says of its shape, for the KDL Schema
  # of the configuration file: whether the option takes a list, and the
  # types of its values.
  class ConfigureTypesKindsTest < Minitest::Test
    parallelize_me!

    def test_the_options_that_take_a_list_are_the_ones_whose_kind_is_a_list
      assert_equal(
        %w[scope reporters permit minitest.testFiles rspec.testFiles],
        Orchestrator::Configure::Config::OPTIONS.keys.select { |name| Orchestrator::Configure::Types::KINDS[name].list? }
      )
    end

    def test_a_kind_names_each_type_of_value_that_it_takes
      assert_equal(
        [%w[string], ["whole number", "string"], %w[number null], %w[boolean], %w[number], ["web address"]],
        %w[scope concurrency andon force timeoutMS dashboard.baseUrl].map { |name| Orchestrator::Configure::Types::KINDS[name].types }
      )
    end

    def test_the_kind_of_a_name_that_is_no_option_names_no_type
      assert_empty(Orchestrator::Configure::Types::KINDS["colour"].types)
    end
  end
end
