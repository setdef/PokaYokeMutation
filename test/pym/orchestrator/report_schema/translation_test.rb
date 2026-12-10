# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/red_rabbit_result"
require "pym/orchestrator/report_schema/translation"

module PokaYokeMutation
  module Orchestrator
    module ReportSchema
      # Checks that the documents in the report schema get Stryker's word for
      # each of the model's statuses.
      class TranslationTest < Minitest::Test
        parallelize_me!

        def test_each_status_of_the_model_has_the_schemas_word
          schema = %w[Killed Survived NoCoverage CompileError RuntimeError Timeout Ignored]

          assert_equal(schema, RedRabbitResult::STATUSES.map { |status| Translation.status(status) })
        end

        def test_a_pending_red_rabbit_stays_pending
          assert_equal("Pending", Translation.status("Pending"))
        end
      end
    end
  end
end
