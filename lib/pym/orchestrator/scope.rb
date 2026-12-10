# frozen_string_literal: true

require_relative "scope/anywhere"
require_relative "scope/area"
require_relative "scope/areas"
require_relative "scope/every"
require_relative "scope/named"

module PokaYokeMutation
  module Orchestrator
    module Scope
      EVERY = Every.new
      ANYWHERE = Anywhere.new
      public_constant(:EVERY, :ANYWHERE)
    end
  end
end
