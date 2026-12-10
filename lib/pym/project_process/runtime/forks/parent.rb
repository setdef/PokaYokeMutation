# frozen_string_literal: true

require_relative "lines"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Forks
        class Parent
          def self.take(path)
            # A child that recorded nothing wrote no file.
            return [] unless File.exist?(path)

            lines = File.binread(path).lines
            File.delete(path)
            # A line with no end is one that a child still running was writing.
            lines.select { |line| line.end_with?("\n") }
          end

          def initialize(folder)
            @folder = folder
            @count = 0
            @paths = []
          end

          def path
            @count += 1
            path = File.join(@folder, "fork-#{@count}.hits")
            @paths << path
            path
          end

          def drain(buckets)
            lines = Lines.new(buckets)
            @paths.each { |path| lines.apply(Parent.take(path)) }
            @paths.clear
            nil
          end

          def recorded(_ids, _bucket)
            nil
          end

          def load_began(_path)
            nil
          end
        end
      end
    end
  end
end
