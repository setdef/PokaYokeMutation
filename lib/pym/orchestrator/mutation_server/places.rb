# frozen_string_literal: true

require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Places
        NUL = "A path from the client holds a NUL byte."
        private_constant(:NUL)

        def initialize(root)
          @root = root
        end

        def of(path)
          # From the root, as the protocol's paths are, unless whole. A ~ is a
          # folder's name here, as no client means the user's folder.
          whole = File.absolute_path(path, @root)
          File.exist?(whole) ? File.realpath(whole) : whole
        rescue ArgumentError
          raise(Fault.invalid_params(NUL))
        end
      end
    end
  end
end
