# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class WriteTarget
        HOPS = 40
        private_constant(:HOPS)

        def initialize(path, hops = 0)
          @path = path
          @hops = hops
        end

        def to_s
          File.realpath(@path)
        rescue Errno::ENOENT
          lands
        end

        private def lands
          parent = leading_to(File.dirname(@path), @hops)
          entry = File.join(parent, File.basename(@path))
          return entry unless File.symlink?(entry)

          raise(Errno::ELOOP, entry) if @hops >= HOPS

          leading_to(File.expand_path(File.readlink(entry), parent), @hops + 1)
        end

        private def leading_to(path, hops)
          self.class.new(path, hops).to_s
        end
      end
    end
  end
end
