# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      module OlderRuby
        FIRST_SUPPORTED_MAJOR = 4
        PAGE = "https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/reference/supported-rubies-and-systems.md" \
          "#known-problems-on-ruby-33-and-34"
        private_constant(:FIRST_SUPPORTED_MAJOR, :PAGE)

        def self.notify(version, log)
          # Log#puts, which writes at every log level: a verification on a
          # Ruby with known problems has to say so every time.
          log.puts(message(version)) if Integer(version.split(".").first, 10) < FIRST_SUPPORTED_MAJOR
          nil
        end

        def self.message(version)
          "Poka-Yoke Mutation doesn't support Ruby #{version}, the Ruby that runs your poka-yokes. " \
            "Problems found on Ruby 3.3 and 3.4 are listed at #{PAGE}"
        end
        private_class_method(:message)
      end
    end
  end
end
