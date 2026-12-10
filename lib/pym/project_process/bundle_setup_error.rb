# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    class BundleSetupError < StandardError
      def self.raised(error)
        new("#{error.class}: #{error.message}")
      end
    end
  end
end
