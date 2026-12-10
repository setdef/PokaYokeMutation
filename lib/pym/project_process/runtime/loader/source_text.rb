# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        class SourceText < Data.define(:bytes)
          CRLF = "\r\n"
          LF = "\n"
          private_constant(:CRLF, :LF)

          def self.of(text)
            # File.read on Windows reads in text mode, which turns each CRLF into
            # LF, and File.binread keeps it, so the two read one file alike only
            # once each CRLF is a LF.
            new(bytes: text.b.gsub(CRLF, LF).freeze)
          end

          def self.read(path)
            of(File.binread(path))
          rescue SystemCallError
            nil
          end

          def self.sizes(path)
            # File.read on Windows drops a file's carriage returns, so its text
            # can come in either size.
            bytes = File.binread(path)
            [bytes.bytesize, of(bytes).size].uniq
          rescue SystemCallError
            []
          end

          def size
            bytes.bytesize
          end

          # @dynamic bytes
        end
      end
    end
  end
end
