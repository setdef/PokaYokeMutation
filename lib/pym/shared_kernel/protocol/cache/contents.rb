# frozen_string_literal: true

require_relative "../cache"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Cache
        class Contents < Data.define(:sources, :templates)
          def write(directory)
            Cache.write(directory, sources, templates)
          end

          # @dynamic sources, templates
        end
      end
    end
  end
end
