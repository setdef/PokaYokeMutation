# frozen_string_literal: true

require_relative("../../wording/sentence_list")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class ListeningLine
          WHO = {
            true => "Any user of this computer can connect.",
            false => "Any computer that reaches %<reach>s can connect.",
          }.freeze
          TEXT = "Listening on %<addresses>s. %<who>s The first connection is served, and the server ends when it does."
          private_constant(:WHO, :TEXT)

          def initialize(addresses)
            @addresses = addresses
          end

          def to_s
            format(TEXT, addresses: listed, who: format(WHO[loopbacks_only?], reach:))
          end

          private def listed
            Wording::SentenceList.new(@addresses.map(&:to_s)).to_s
          end

          private def reach
            @addresses.one? ? "this address" : "one of these addresses"
          end

          private def loopbacks_only?
            @addresses.all?(&:loopback?)
          end
        end
      end
    end
  end
end
