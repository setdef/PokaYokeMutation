# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks which of the runtime's constants a caller can reach.
  class ConstantsTest < Minitest::Test
    parallelize_me!

    # The messages are the runtime's own, and no caller should match on them.
    def test_the_runtimes_messages_and_labels_are_private
      constants = [
        [ProjectProcess::Runtime::Buckets, :NO_POKA_YOKE_RUNNING],
        [ProjectProcess::Runtime::Stack, :TOP_LEVEL_LABELS],
        [ProjectProcess::Runtime::ProcessCollector, :SECOND_GREEN_RABBIT_TEST],
      ]

      assert_empty(constants.select { |owner, name| owner.constants.include?(name) })
    end
  end
end
