# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Switch
          ACTIVE = "::PokaYokeMutation::Active"
          public_constant(:ACTIVE)

          def self.opening(branches)
            choice = branches.one? ? ternary(branches) : chain(branches)
            "#{choice}#{ACTIVE}.hit(#{branches.map(&:id).join(', ')}); ("
          end

          def self.closing(branches)
            branches.one? ? ")))" : ")) end)"
          end

          def self.ternary(branches)
            branches.map { |branch| "(#{condition(branch)} ? #{red_rabbit(branch)} : (" }
              .join
          end
          private_class_method(:ternary)

          def self.chain(branches)
            clauses = branches.map { |branch| "#{condition(branch)} then #{red_rabbit(branch)}" }
            "(if #{clauses.join(' elsif ')} else ("
          end
          private_class_method(:chain)

          def self.condition(branch)
            "#{ACTIVE}.id == #{branch.id}"
          end
          private_class_method(:condition)

          def self.red_rabbit(branch)
            "(#{ACTIVE}.ran; (#{branch.text}))"
          end
          private_class_method(:red_rabbit)
        end
      end
    end
  end
end
