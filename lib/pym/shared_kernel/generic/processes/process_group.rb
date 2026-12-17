# frozen_string_literal: true

require "rbconfig"
require_relative "lifeline"
require_relative "sweep"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module ProcessGroup
          module Grouped
            KEEPER = File.join(File.dirname(__FILE__), "keeper.sh")
            KEEPER_CLOSES = { out: :close, err: :close, close_others: true }.freeze
            LIFELINE = Lifeline.new
            private_constant(:KEEPER, :KEEPER_CLOSES, :LIFELINE)

            def self.spawn_options(group)
              { pgroup: group }
            end

            def self.target(group)
              -group
            end

            def self.keep(environment, process, sweep = [])
              # The keeper leads the group and starts before the process that
              # joins it, so no moment comes when that process runs without it.
              # A keeper stays in the group until it is reaped, and POSIX lets no
              # new group take the ID of a group that still has a member. Its
              # standard input is this process's lifeline, so it kills its group,
              # as a member whose ID is still the group's, once this process ends.
              watched = LIFELINE.end_to_watch
              # The script is a file, and each word goes to the system as its own
              # argument, so no text is ever parsed by a shell.
              process.spawn(environment, "/bin/sh", KEEPER, *sweep, pgroup: true, in: watched, **KEEPER_CLOSES)
            end

            def self.kill(group, process)
              process.kill(:KILL, target(group))
            end

            def self.release(keeper, process)
              # The keeper has ended, or the kill of its group has just ended it.
              process.wait2(keeper)
              nil
            rescue Errno::ECHILD
              # Something else reaped it, such as the project's code in the parent
              # that forks.
              nil
            end
          end

          module Swept
            SWEEP = [
              RbConfig.ruby,
              "--disable=gems,rubyopt",
              "-r",
              File.join(File.dirname(__FILE__), "sweep.rb"),
              "-e",
              "module PokaYokeMutation; SharedKernel::Generic::Processes::Sweep.own_group; end",
            ].freeze
            private_constant(:SWEEP)

            def self.spawn_options(group)
              Grouped.spawn_options(group)
            end

            def self.target(group)
              Grouped.target(group)
            end

            def self.keep(environment, process)
              Grouped.keep(environment, process, SWEEP)
            end

            def self.kill(group, process)
              Sweep.kill(target(group), process)
            end

            def self.release(keeper, process)
              Grouped.release(keeper, process)
            end
          end

          module Single
            def self.spawn_options(_group)
              # A group of its own is how Windows keeps a console's Ctrl-C from
              # reaching the process, so it never raises Interrupt in the
              # project's code with a red rabbit active. The orchestrator ends the
              # process itself. The group is no scope for a kill here.
              { new_pgroup: true }
            end

            def self.target(pid)
              pid
            end

            def self.keep(_environment, _process)
              nil
            end

            def self.kill(pid, process)
              process.kill(:KILL, target(pid))
            end

            def self.release(_keeper, _process)
              nil
            end
          end

          SYSTEM = {
            # A lookup in place of a condition, so each system takes one path
            # through the code, and the tests cover every module on every system.
            # macOS lets a child that a member of a group forks while a kill of
            # the group goes through escape the kill. Linux doesn't.
            [true, true] => Swept,
            [true, false] => Grouped,
            [false, false] => Single,
          }[[Process.respond_to?(:setpgid), RUBY_PLATFORM.include?("darwin")]]
          public_constant(:Grouped, :Swept, :Single, :SYSTEM)

          def self.kill(id, process = Process, system = SYSTEM)
            # KILL and no gentler signal first: Ruby turns TERM into an exception
            # that runs every ensure clause and at_exit block, the project's
            # included, with the red rabbit still active.
            system.kill(id, process)
            nil
          rescue Errno::ESRCH, Errno::EPERM
            # Nothing is left to end. macOS refuses to signal a group whose only
            # members have ended and wait to be reaped, with EPERM.
            nil
          end
        end
      end
    end
  end
end
