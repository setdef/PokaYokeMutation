# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module ValueTypes
        STRING = "string"
        WEB_ADDRESS = "web address"
        NUMBER = "number"
        WHOLE_NUMBER = "whole number"
        BOOLEAN = "boolean"
        public_constant(:STRING, :WEB_ADDRESS, :NUMBER, :WHOLE_NUMBER, :BOOLEAN)
      end
    end
  end
end
