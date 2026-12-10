# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class ActiveRedRabbit < Data.define(:id)
        def hit(*)
          nil
        end

        def load_began(_path)
          nil
        end

        # @dynamic id
      end
    end
  end
end
