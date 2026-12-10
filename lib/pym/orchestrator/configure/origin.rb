# frozen_string_literal: true

require_relative("kdl_values")

module PokaYokeMutation
  module Orchestrator
    class Configure
      class Origin < Data.define(:label, :null, :spelling, :showing)
        NONE = "none"
        KEBAB_CASE = -> (name) { name.gsub(/(?<=[a-z0-9])(?=[A-Z])/, "-").downcase }
        FLAG = -> (name) { "--#{KEBAB_CASE.call(name)}" }
        INSPECTED = -> (value) { format("%p", value) }
        public_constant(:NONE)
        private_constant(:KEBAB_CASE, :FLAG, :INSPECTED)

        def self.flags
          new(label: nil, null: NONE, spelling: FLAG)
        end

        def self.kdl(label)
          new(label:, null: "#null", spelling: KEBAB_CASE, showing: KdlValues::SHOW)
        end

        def self.answer(label)
          new(label:, spelling: KEBAB_CASE)
        end

        def initialize(label:, spelling:, null: "null", showing: INSPECTED)
          super
        end

        def spell(name)
          spelling.call(name)
        end

        def show(value)
          showing.call(value)
        end

        def mention(name)
          %("#{spell(name)}" #{label ? "in #{label}" : 'on the command line'})
        end

        # @dynamic label, null, spelling, showing
      end
    end
  end
end
