# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Packing
        def self.pack(bytes)
          [bytes].pack("m0")
        end

        def self.unpack(text)
          text.unpack1("m").to_s
        end
      end
    end
  end
end
