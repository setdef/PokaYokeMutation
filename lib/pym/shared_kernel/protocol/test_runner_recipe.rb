# frozen_string_literal: true

require "json"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      class TestRunnerRecipe < Data.define(:name, :options)
        NAMES = %w[minitest rspec].freeze
        MINITEST_HELPER = "test/test_helper.rb"
        public_constant(:NAMES, :MINITEST_HELPER)

        def self.build_from_words(runners, root, words)
          name, options = words
          # The name is checked first, so a recipe that can't be built leaves its options unread.
          runner(runners, name).new(root, **keywords(options))
        end

        def self.runner(runners, name)
          runners[name] or raise(ArgumentError, "No test runner is named #{name.inspect}.")
        end

        def initialize(name:, options: {})
          super
        end

        def words
          [name, JSON.generate(options)]
        end

        def self.keywords(word)
          parsed = begin
            JSON.parse(word.to_s, symbolize_names: true)
          rescue JSON::ParserError
            nil
          end
          unless parsed.is_a?(Hash)
            raise(ArgumentError, "The test runner's options, #{word.inspect}, aren't a JSON object.")
          end

          parsed
        end
        private_class_method(:keywords)

        # @dynamic name, options
      end
    end
  end
end
