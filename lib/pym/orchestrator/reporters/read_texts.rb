# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class ReadTexts < Data.define(:texts, :test_texts)
        def self.none
          nothing = Hash(nil).freeze
          new(texts: nothing, test_texts: nothing)
        end

        # @dynamic texts, test_texts
      end
    end
  end
end
