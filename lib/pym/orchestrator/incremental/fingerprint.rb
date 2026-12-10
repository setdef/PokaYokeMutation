# frozen_string_literal: true

require "digest"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module Fingerprint
        def self.of(parts)
          digest = Digest::SHA256.new
          parts.each do |part|
            # Each part's length goes first, so that no two lists of parts give
            # the same bytes.
            bytes = part.b
            digest << [bytes.bytesize].pack("Q>") << bytes
          end
          digest.hexdigest
        end
      end
    end
  end
end
