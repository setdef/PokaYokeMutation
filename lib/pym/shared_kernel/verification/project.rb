# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Project < Data.define(:root, :ruby, :search_path)
        def initialize(root:, ruby:, search_path: nil)
          super
        end

        # @dynamic root, ruby, search_path
      end
    end
  end
end
