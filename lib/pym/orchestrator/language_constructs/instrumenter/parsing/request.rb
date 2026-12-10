# frozen_string_literal: true

require "json"
require_relative "../../../../shared_kernel/protocol/packing"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          module Request
            def self.source(source)
              JSON.generate({ source: SharedKernel::Protocol::Packing.pack(source), encoding: source.encoding.name })
            end

            def self.plains(plains)
              JSON.generate({ plains: plains.map { |plain| patches(plain) } })
            end

            def self.patches(plain)
              plain.patches.map { |patch| [patch.start_offset, patch.end_offset, SharedKernel::Protocol::Packing.pack(patch.text)] }
            end
            private_class_method(:patches)
          end
        end
      end
    end
  end
end
