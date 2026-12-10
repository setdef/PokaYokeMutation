# frozen_string_literal: true

require_relative "file_digest"
require_relative "fingerprint"
require_relative "test_files"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class LoadedFiles
        def initialize(green_rabbit_test, test_files, digest = FileDigest.new)
          @green_rabbit_test = green_rabbit_test
          @test_files = test_files
          @digest = digest
        end

        def fingerprint
          Fingerprint.of(paths.flat_map { |path| [path, @digest.of(path)] })
        end

        private def paths
          files = @green_rabbit_test.files_loaded.filter_map { |path| path.b unless @test_files.include?(path) }
          files.uniq!
          files.sort!
        end
      end
    end
  end
end
