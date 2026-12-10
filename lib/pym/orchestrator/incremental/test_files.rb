# frozen_string_literal: true

require_relative "file_digest"
require_relative "rests_on"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class TestFiles
        def self.real(path)
          bytes = path.b
          return bytes unless File.absolute_path?(bytes)

          begin
            File.realpath(bytes).b
          rescue SystemCallError
            bytes
          end
        end

        def self.of(root, test_runner, green_rabbit_test)
          new(root, RestsOn.of(test_runner, green_rabbit_test.results.map(&:poka_yoke)))
        end

        def initialize(root, rests_on, digest = FileDigest.new)
          @root = root.b
          @rests_on = rests_on
          @digest = digest
        end

        attr_reader :rests_on

        def digests
          names.to_h { |file| [file, @digest.of(whole(file))] }
        end

        def include?(path)
          real_paths.include?(TestFiles.real(path))
        end

        private def real_paths
          # Ruby lists a file under its real path for some loads and under the
          # path as written for others.
          @real_paths ||= names.to_set { |file| TestFiles.real(whole(file)) }
        end

        private def whole(file)
          File.absolute_path(file.b, @root)
        end

        private def names
          files = @rests_on.values.flatten
          files.uniq!
          files
        end

        # @dynamic rests_on
      end
    end
  end
end
