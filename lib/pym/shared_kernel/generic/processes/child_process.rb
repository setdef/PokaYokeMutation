# frozen_string_literal: true

require_relative "adoption"
require_relative "host"
require_relative "kept_group"
require_relative "timer"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class ChildProcess
          ENDING_SECONDS = 0.01
          PAUSE_SECONDS = 0.0001
          public_constant(:ENDING_SECONDS)
          private_constant(:PAUSE_SECONDS)

          module LostStatus
            def self.exitstatus
              nil
            end

            def self.termsig
              nil
            end
          end

          attr_reader :pid

          def self.started(keeper_environment, host = Host.running, recorded: RecordedGroups.new(nil))
            # The group, and its keeper, come first, so that a KILL of this
            # process at any moment of the start leaves no process in the group
            # with nothing to end it.
            process = host.process
            group = KeptGroup.new(keeper_environment, process, host.system, recorded)
            child = new(group.starting { yield(group) }, group, process)
            Adoption.new(child, group, process).call
          end

          def initialize(pid, group, process = Process)
            @pid = pid
            @process = process
            @status = nil
            @group = group
          end

          def reap(seconds = 0)
            moment = Timer.new(0, seconds)
            reap_now
            until reaped? || moment.over?
              sleep(PAUSE_SECONDS)
              reap_now
            end
          end

          def reaped?
            @status ? true : false
          end

          def running?
            reap_now
            !reaped?
          end

          def end_now
            return unless running?

            @group.kill
            status
            @group.release
          end

          def status
            @status ||= @process.wait2(@pid).last
          rescue Errno::ECHILD
            @status = LostStatus
          end

          def kill_rest
            @group.kill_rest
          end

          def stop
            # The process itself only until it has been reaped, because from
            # then on its ID may belong to another process. What it left in its
            # group dies either way.
            running? ? end_now : kill_rest
            nil
          end

          private def reap_now
            # Without waiting, so one thread can look after many processes.
            @status ||= @process.wait2(@pid, Process::WNOHANG)&.last
            nil
          rescue Errno::EINTR
            # Ruby on Windows answers so when an interrupt reaches the look, and
            # may have let the process go with it. Ruby asks again itself for a
            # wait that blocks.
            retry
          rescue Errno::ECHILD
            # Ruby no longer has the process, and so it has ended, and its ID may
            # be another process's.
            @status = LostStatus
            nil
          end

          # @dynamic pid
        end
      end
    end
  end
end
