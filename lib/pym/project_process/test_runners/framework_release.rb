# frozen_string_literal: true

require_relative "../../shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class FrameworkRelease
        REFUSED = "Your poka-yokes loaded %<name>s %<found>s, and the %<runner>s test runner takes " \
          "%<name>s %<taken>s, so pym can't run red rabbits through them. " \
          'Require a release that it takes in your Gemfile, such as gem "%<gem>s", "%<requirement>s", ' \
          'or, in a project with no Gemfile, install one with gem install %<gem>s -v "%<requirement>s".'
        private_constant(:REFUSED)

        def self.minitest
          new(name: "Minitest", runner: "minitest", requirement: "~> 6.0", taken: "6")
        end

        def self.rspec
          new(name: "rspec-core", runner: "rspec", requirement: "~> 3.13", taken: "3.13, or a later 3.x release")
        end

        def initialize(name:, runner:, requirement:, taken:)
          @name = name
          @runner = runner
          @requirement = Gem::Requirement.new(requirement)
          @taken = taken
        end

        def check(found)
          return if @requirement.satisfied_by?(Gem::Version.new(found))

          raise(SharedKernel::Generic::UnsupportedError, format(REFUSED, found:, **named))
        end

        private def named
          { name: @name, runner: @runner, taken: @taken, gem: @name.downcase, requirement: @requirement.to_s }
        end
      end
    end
  end
end
