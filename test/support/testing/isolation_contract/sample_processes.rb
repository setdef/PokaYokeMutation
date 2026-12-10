# frozen_string_literal: true

require_relative("../../../test_helper")

module PokaYokeMutation
  module Testing
    module IsolationContract
      # The processes that ran the sample project's code. Each records its process ID
      # as the name of a file in the project's `pids` folder, and holds a lock on that
      # file for as long as it lives, because signal 0 can't tell on Windows whether
      # a process ended: it finds a process that ended while anything still holds a
      # handle to it.
      module SampleProcesses
        def self.running(root)
          alive = Dir.glob(File.join(root, "pids", "*")).reject { |path| ended?(path) }
          alive.map { |path| Integer(File.basename(path), 10) }
        end

        def self.ended?(path)
          # The lock is free once the process that took it has ended, however
          # it ended.
          locked = File.open(path) { |file| file.flock(File::LOCK_EX | File::LOCK_NB) }
          locked.eql?(0)
        end
      end
    end
  end
end
