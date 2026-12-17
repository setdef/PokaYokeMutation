# frozen_string_literal: true

require_relative "process_group"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Host < Data.define(:process, :system)
          def self.with(process)
            new(process:, system: ProcessGroup::SYSTEM)
          end

          def self.running
            with(::Process)
          end

          # @dynamic process, system
        end
      end
    end
  end
end
