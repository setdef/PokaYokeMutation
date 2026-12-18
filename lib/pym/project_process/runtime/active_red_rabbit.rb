# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class ActiveRedRabbit < Data.define(:id, :hit_limit)
        def initialize(id:, hit_limit: nil)
          super
        end

        def hit(*)
          nil
        end

        def load_began(_path)
          nil
        end

        def ran
          limit = hit_limit
          # Another Ractor can't reach the count, so the red rabbit's code that runs there runs
          # on until the red rabbit test's time limit.
          HIT_COUNT.ran(limit) if limit && Ractor.current.equal?(Ractor.main)
          nil
        end

        # @dynamic id, hit_limit
      end
    end
  end
end
