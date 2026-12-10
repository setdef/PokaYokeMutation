# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/timer"

module PokaYokeMutation
  module ProjectProcess
    class GroupJoin
      JOIN_SECONDS = 5
      PAUSE_SECONDS = 0.001
      private_constant(:JOIN_SECONDS, :PAUSE_SECONDS)

      def initialize(process = Process)
        @process = process
      end

      def call(group)
        # The group of the keeper, which started before this child, so that
        # killing the group ends whatever the child's poka-yokes started too. The
        # parent does the same for the child, and whichever runs first wins.
        clock = -> { @process.clock_gettime(Process::CLOCK_MONOTONIC) }
        moment = SharedKernel::Generic::Processes::Timer.new(0, JOIN_SECONDS, clock:)
        sleep(PAUSE_SECONDS) until joined_after_asking?(group, moment)
      end

      private def joined_after_asking?(group, moment)
        @process.setpgid(0, group)
        true
      rescue Errno::EPERM
        # macOS now and then refuses the child's call while the parent's
        # runs. The parent's call puts the child in the group, and on a
        # loaded machine it can end after the refusal.
        joined = @process.getpgrp == group
        raise if moment.over? && !joined

        joined
      end
    end
  end
end
