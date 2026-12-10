# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        class Served
          def initialize(preloaded = [])
            # Two threads can load two files at once, and each load reaches the
            # hook on the thread that loads it.
            @lock = Mutex.new
            @files = Set.new
            @preloaded = Set.new(preloaded).freeze
          end

          def add(path)
            @lock.synchronize { @files << path }
            nil
          end

          def include?(path)
            @lock.synchronize { @files.include?(path) }
          end

          def preloaded?(path)
            @preloaded.include?(path)
          end
        end
      end
    end
  end
end
