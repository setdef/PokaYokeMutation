# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class HitCounts
        def initialize
          @counts = Hash.new(0)
        end

        def count(ids)
          # Counted without a lock, which would cost each hit the lock's time. Under the GVL,
          # Hash#[] and Hash#[]= on an Integer key never see another thread's change half made,
          # so a hit can go uncounted only if another thread hits the same red rabbit between the
          # two, and the limit is a hundred times the count.
          counts = @counts
          ids.each { |id| counts[id] += 1 }
          nil
        end

        def to_h
          @counts.dup
        end
      end
    end
  end
end
