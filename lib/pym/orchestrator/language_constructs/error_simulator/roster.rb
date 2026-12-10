# frozen_string_literal: true

require_relative "made"
require_relative "original"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Roster
          def initialize(file:, source:, first_id:)
            @file = file
            @original = Original.new(source)
            @first_id = first_id
          end

          def made(candidates)
            live, ignored = distinct(candidates).each.with_index(@first_id)
              .partition { |candidate, _id| candidate.live? }
            Made.new(
              red_rabbits: live.map { |candidate, id| candidate.red_rabbit(@file, id) },
              ignored: ignored.map { |candidate, id| candidate.ignored(@file, id) }
            )
          end

          private def distinct(candidates)
            live = Set.new
            candidates.reject do |candidate|
              change = change_of(candidate)
              !change || (candidate.live? && !live.add?(change))
            end
          end

          private def change_of(candidate)
            @original.change(candidate.edit)
          end
        end
      end
    end
  end
end
