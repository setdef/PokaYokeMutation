# frozen_string_literal: true

require_relative("../../../test_helper")

module PokaYokeMutation
  module Testing
    module IsolationContract
      # The library of the contract's sample project: one method and a few kinds of
      # state, and its instrumented source.
      module SampleLibrary
        PATH = "lib/isolation_sample.rb"
        REJECTED = 1
        STATIC = 3
        SOURCE = <<~RUBY
          module IsolationSample
            LOADED = :original
            LIST = []
            @@count = 0

            def self.value
              :original
            end

            def self.count
              @@count
            end
          end
        RUBY
        INSTRUMENTED = SOURCE.sub(
          "  :original\n",
          "  (::PokaYokeMutation::Active.id == #{REJECTED} ? :changed : " \
            "(::PokaYokeMutation::Active.hit(#{REJECTED}); :original))\n"
        ).sub(
          "LOADED = :original",
          "LOADED = (::PokaYokeMutation::Active.id == #{STATIC} ? :changed : " \
            "(::PokaYokeMutation::Active.hit(#{STATIC}); :original))"
        ).freeze
        public_constant(:INSTRUMENTED, :PATH, :REJECTED, :SOURCE, :STATIC)
      end
    end
  end
end
