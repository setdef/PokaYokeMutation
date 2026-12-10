# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/tail"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class OutputFiles
        def initialize(folder)
          @folder = folder
        end

        def paths(name)
          [File.join(@folder, "#{name}.out"), File.join(@folder, "#{name}.err")]
        end

        def tail(name)
          path = paths(name).last
          # A process that ended before it started writes no file.
          return "" unless File.exist?(path)

          # Only the end of the file is read, so a file of any size costs the
          # same.
          tail = SharedKernel::Generic::Processes::Tail
          tail.new.<<(File.binread(path, tail::BYTES, [File.size(path) - tail::BYTES, 0].max).to_s).to_s
        end
      end
    end
  end
end
