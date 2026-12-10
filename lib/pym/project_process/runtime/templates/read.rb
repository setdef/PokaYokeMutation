# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Read < Data.define(:bom, :crlf)
          BOM = "\xEF\xBB\xBF".b.freeze
          CRLF = "\r\n"
          LF = "\n"
          private_constant(:BOM, :CRLF, :LF)

          ALL = [
            new(bom: true, crlf: true),
            new(bom: false, crlf: true),
            new(bom: true, crlf: false),
            new(bom: false, crlf: false),
          ].freeze
          public_constant(:ALL)

          def self.of(original, bytes)
            ALL.find { |read| read.call(original) == bytes }
          end

          def call(bytes)
            # A read in text mode on Windows turns each CRLF into a LF, and a
            # read with "bom|utf-8" leaves out a byte order mark at the start.
            kept = bom ? bytes : bytes.delete_prefix(BOM)
            crlf ? kept : kept.gsub(CRLF, LF)
          end

          def rank
            ALL.index(self) || ALL.size
          end

          # @dynamic bom, crlf
        end
      end
    end
  end
end
