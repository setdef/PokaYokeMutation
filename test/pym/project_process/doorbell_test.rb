# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/doorbell"

module PokaYokeMutation
  # The pipe on which a worker started ahead says that a red rabbit test ended.
  class DoorbellTest < Minitest::Test
    parallelize_me!

    def test_a_doorbell_takes_the_pipe_off_standard_output_and_rings_with_a_line
      rings, output = IO.pipe
      doorbell = ProjectProcess::Doorbell.taken(output)
      output.write("written by the project")
      output.close
      doorbell.ring

      assert_equal("\n", rings.read_nonblock(64))
    ensure
      rings&.close
    end

    def test_a_ring_after_the_orchestrator_has_gone_is_quiet
      rings, bell = IO.pipe
      rings.close

      assert_nil(ProjectProcess::Doorbell.new(bell).ring)
    ensure
      bell&.close
    end
  end
end
