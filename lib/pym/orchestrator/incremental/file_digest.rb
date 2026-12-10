# frozen_string_literal: true

require "digest"
require "securerandom"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class FileDigest
        NO_FILE = "no file"
        SHA256 = -> (path) { Digest::SHA256.file(path).hexdigest }
        private_constant(:NO_FILE, :SHA256)

        def initialize(read = SHA256)
          @read = read
        end

        def of(path)
          # A feature built into Ruby has a name and no path, and only a regular file is read, so a
          # named pipe can't block the verification.
          return NO_FILE unless File.absolute_path?(path) && File.file?(path)

          @read.call(path)
        rescue SystemCallError
          # A file that can't be read can't show that it is unchanged, so its
          # digest matches no other.
          "unreadable #{SecureRandom.uuid}"
        end
      end
    end
  end
end
