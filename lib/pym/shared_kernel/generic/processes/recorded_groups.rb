# frozen_string_literal: true

require_relative "process_group"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class RecordedGroups
          def initialize(folder, pid = nil)
            @folder = folder
            @pid = pid
            @owner = nil
          end

          def of(pid)
            RecordedGroups.new(@folder, pid)
          end

          def recording?
            @folder ? true : false
          end

          def open(owner = ::Process.pid)
            folder = @folder or return

            # Fixed here, in the process whose reaper reads the file, so a
            # process that it forks, as Rails' isolated tests and parallel
            # workers are, records in the same file under the ID it inherited.
            @owner = owner
            Dir.mkdir(folder)
            nil
          rescue Errno::EEXIST
            nil
          end

          def record(group)
            folder = @folder or return
            owner = @owner or return

            # Opened for each line and closed again, so the project's code never
            # sees a descriptor of it, and the line is in the file as soon as the
            # group exists, before any kill can come.
            File.open(File.join(folder, owner.to_s), "a") { |file| file.puts(group) }
            nil
          end

          def kill(process, system)
            taken.each { |group| ProcessGroup.kill_group(group, process, system) }
            nil
          end

          private def taken
            path = recorded or return []

            groups = File.foreach(path).map { |line| Integer(line, 10) }
            # Gone before the kills, so that a second kill finds nothing to
            # kill: once a group has no member left, its ID may be another's.
            File.delete(path)
            groups
          end

          private def recorded
            folder = @folder or return
            pid = @pid or return

            path = File.join(folder, pid.to_s)
            path if File.exist?(path)
          end
        end
      end
    end
  end
end
