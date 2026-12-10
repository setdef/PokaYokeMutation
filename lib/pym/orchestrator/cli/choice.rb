# frozen_string_literal: true

require_relative("../configure/error")
require_relative("../wording/sentence_list")

module PokaYokeMutation
  module Orchestrator
    class CLI
      class Choice
        def self.listed(names, conjunction)
          Wording::SentenceList.new(names.map(&:inspect), conjunction).to_s
        end

        def initialize(option, what, known)
          @option = option
          @what = what
          @known = known
        end

        def check(names)
          unknown = names - @known
          return if unknown.empty?

          raise(
            Configure::Error,
            "pym has no #{@what} named #{Choice.listed(unknown, 'or')}. " \
              "The #{@option} option takes #{Choice.listed(@known, 'and')}."
          )
        end
      end
    end
  end
end
