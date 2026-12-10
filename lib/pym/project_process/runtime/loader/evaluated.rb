# frozen_string_literal: true

require_relative "source_text"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        class Evaluated
          def initialize(paths)
            # Two threads can evaluate text at once.
            @lock = Mutex.new
            @paths = paths
            @files = {}
          end

          def compiled(script, where)
            @lock.synchronize do
              file = match(script)
              @files[file] ||= where if file
            end
            nil
          end

          def files
            @lock.synchronize { @files.dup }
          end

          private def match(script)
            # Most evaluations are of short strings that no file's size matches,
            # and each such one costs a Hash lookup and no read.
            candidates = sizes[script.bytesize] or return
            text = SourceText.of(script)
            candidates.find { |path| SourceText.read(path) == text }
          end

          private def sizes
            # The files are read at the first evaluation, so a process that
            # evaluates no text reads none.
            @sizes ||= @paths
              .flat_map { |path| SourceText.sizes(path).product([path]) }
              .group_by(&:first)
              .transform_values { |pairs| pairs.map(&:last) }
          end
        end
      end
    end
  end
end
