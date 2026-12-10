# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "../../../namespace"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module Sweep
          PAUSE_SECONDS = 0.0001
          private_constant(:PAUSE_SECONDS)

          def self.kill(target, process = Process)
            # A kill can miss a child that a member forks while the kill goes
            # through, and only a member that runs can fork, so the group is
            # killed until nothing in it runs.
            loop do
              process.kill(:KILL, target)
              sleep(PAUSE_SECONDS)
            end
          rescue Errno::ESRCH, Errno::EPERM
            # macOS answers EPERM for a group whose members have all ended and
            # wait to be reaped.
            nil
          end

          def self.own_group(process = Process)
            from_outside(process.getpgrp, process)
          rescue SystemCallError
            # Kept in the group, as when another group already has this
            # process's ID, it kills the group once, itself included.
            process.kill(:KILL, 0)
            nil
          end

          def self.from_outside(group, process)
            anchor = left(process)
            kill(-group, process)
            process.wait2(anchor)
            nil
          end
          private_class_method(:from_outside)

          def self.left(process)
            # The child ends at once and stays in the group until this process
            # reaps it, so the group keeps its ID while this process, outside
            # it, kills it again and again.
            anchor = process.fork { exit!(0) }
            process.setpgid(0, 0)
            anchor
          end
          private_class_method(:left)
        end
      end
    end
  end
end
