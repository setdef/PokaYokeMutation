# frozen_string_literal: true

require "json"
require_relative "../../verification/green_rabbit_test_result"
require_relative "../../verification/poka_yoke"
require_relative "../../verification/poka_yoke_result"
require_relative "bundle_failure"
require_relative "hit_limit"
require_relative "load_failure"
require_relative "unsupported"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        module Message
          READERS = {
            started: Verification::PokaYoke.method(:from_h).to_proc,
            finished: Verification::PokaYokeResult.method(:from_h).to_proc,
            ended: -> (_value) { true },
            hit_limit: HitLimit.method(:from_h).to_proc,
            error: :to_s.to_proc,
            result: Verification::GreenRabbitTestResult.method(:from_h).to_proc,
            load_error: -> (value) { LoadFailure.new(raised: value.to_s) },
            bundle_error: -> (value) { BundleFailure.new(raised: value.to_s) },
            unsupported: -> (value) { Unsupported.new(value.to_s) },
          }.transform_keys(&:to_s).freeze
          private_constant(:READERS)

          def self.object(line)
            JSON.parse(line)
          rescue JSON::ParserError
            # The line itself, which is no message, so the messages end there.
            line
          end

          def self.started?(line)
            of_kind?(line, "started")
          end

          def self.ended?(line)
            of_kind?(line, "ended")
          end

          def self.of_kind?(line, kind)
            # A whole line only, because the rest of one the process is still
            # writing can't be read yet.
            return false unless line.end_with?("\n")

            object = object(line)
            object.is_a?(Hash) && object.key?(kind)
          end
          private_class_method(:of_kind?)

          def self.read(object)
            return unless object.is_a?(Hash) && object.size == 1

            kind, value = object.first
            READERS[kind]&.call(value)
          rescue ArgumentError, KeyError, NoMethodError, TypeError
            nil
          end
        end
      end
    end
  end
end
