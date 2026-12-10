# frozen_string_literal: true

require "uri"

module PokaYokeMutation
  module Orchestrator
    class Configure
      module WebAddress
        SCHEMES = %w[http https].freeze
        private_constant(:SCHEMES)

        def self.valid?(value)
          return false unless value.is_a?(String)

          uri = URI.parse(value)
          SCHEMES.include?(uri.scheme) && !uri.host.to_s.empty? && [uri.query, uri.fragment].none?
        rescue URI::InvalidURIError
          false
        end
      end
    end
  end
end
