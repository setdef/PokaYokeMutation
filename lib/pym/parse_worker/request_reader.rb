# frozen_string_literal: true

require "json"
require_relative "../shared_kernel/language_constructs/patch"
require_relative "../shared_kernel/protocol/packing"

module PokaYokeMutation
  class ParseWorker
    module RequestReader
      def self.read(line)
        fields = JSON.parse(line)
        if fields.key?("source")
          return SharedKernel::Protocol::Packing.unpack(fields["source"]).force_encoding(fields["encoding"])
        end

        fields["plains"].map { |patches| patches(patches) }
      end

      def self.patches(fields)
        fields.map { |start, finish, text| SharedKernel::LanguageConstructs::Patch.new(start, finish, SharedKernel::Protocol::Packing.unpack(text)) }
      end
      private_class_method(:patches)
    end
  end
end
