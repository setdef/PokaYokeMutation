# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/cache/path_key"
require_relative "stack"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class PokaYokeRun
        def initialize
          @hits = Set.new
          @loads = Set.new
          @frame_paths = Set.new
          @checked = ObjectSpace::WeakKeyMap.new
        end

        def hits
          @hits.dup
        end

        def loads
          @loads.dup
        end

        def load_began(path)
          @loads << path
          @frame_paths.merge(SharedKernel::Protocol::Cache::PathKey.of_file(path))
          @checked.clear
          nil
        end

        def recorded?(ids)
          ids.all? { |id| @hits.include?(id) } && settled?(ids)
        end

        def record(ids, static)
          bucket = bucket_for(ids, static).merge(ids)
          bucket.equal?(static) ? :static : :poka_yoke
        end

        private def settled?(ids)
          # A red rabbit that this poka-yoke reached first, and that code
          # reached later while a file loaded, is static, so each load clears
          # the IDs already checked. Only a check that found the hit the
          # poka-yoke's own is remembered: a static hit leaves its red rabbit
          # unchecked, so the red rabbit's next hit during the same load is
          # static too. Each thread has its own IDs, because another thread's
          # stack never holds the loading file's top-level frame. The map holds
          # its threads weakly, so it doesn't keep a finished poka-yoke's
          # threads alive.
          return true if @loads.empty?

          checked = @checked[Thread.current]
          checked ? ids.all? { |id| checked.include?(id) } : false
        end

        private def bucket_for(ids, static)
          return @hits if settled?(ids)
          return static if Stack.loading?(@frame_paths)

          (@checked[Thread.current] ||= Set.new).merge(ids)
          @hits
        end
      end
    end
  end
end
