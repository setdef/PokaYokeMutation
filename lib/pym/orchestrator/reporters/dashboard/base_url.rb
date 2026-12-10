# frozen_string_literal: true

require "uri"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class BaseUrl
          def initialize(text)
            # The option's check has parsed it already. A user and a password go no
            # further than this, so that no line that holds the URL can print them.
            @address = URI.parse(text).tap { |address| address.user = nil }
          end

          def to_s
            # Stryker's dashboard documentation writes the address with a slash at its end, which
            # would double the slash that ReportPath starts with.
            @address.to_s.delete_suffix("/")
          end
        end
      end
    end
  end
end
