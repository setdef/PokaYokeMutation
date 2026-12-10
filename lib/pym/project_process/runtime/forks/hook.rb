# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Forks
        class Hook < Module
          def self.fork(recorder)
            path = recorder.fork_path
            pid = yield
            recorder.forked(path) if pid.zero?
            pid
          end

          def initialize(recorder)
            super()
            define_method(:_fork) { Hook.fork(recorder) { _ = super() } }
          end
        end
      end
    end
  end
end
