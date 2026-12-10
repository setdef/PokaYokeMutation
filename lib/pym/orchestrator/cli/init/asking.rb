# frozen_string_literal: true

require_relative("../../configure/error")
require_relative("../../configure/origin")
require_relative("../../configure/reporter_names")
require_relative("../../failures/raised")
require_relative("../choices")
require_relative("../usage/flag_text")
require_relative("checks")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Asking
          include Failures::Raised

          ANSWER = Configure::Origin.answer("your answer")
          private_constant(:ANSWER)

          def self.names(text)
            listed = text.split(",")
            listed.map!(&:strip)
            listed.delete_if(&:empty?)
          end

          def initialize(prompt, root, defaults)
            @prompt = prompt
            @root = root
            @defaults = defaults
          end

          def test_runner
            question = "Test runner (#{Choices::TEST_RUNNER_NAMES.join(' or ')})"
            ask(question, @defaults.test_runner.decided) { |text| text.tap { check("testRunner", text) } }
          end

          def reporters
            question = "Reporters, separated by commas (#{Choices::REPORTER_NAMES.join(', ')})"
            ask(question, @defaults.reporters.join(",")) do |text|
              Configure::ReporterNames.of(Asking.names(text)).tap { |names| check("reporters", names) }
            end
          end

          private def check(option, value)
            Checks.new(@root, { option => value }, ANSWER).call
          end

          private def shown(question, default)
            default ? "#{question} [#{default}]:" : "#{question}:"
          end

          private def ask(question, default)
            text = @prompt.ask(shown(question, default))
            yield(text.empty? ? default.to_s : text)
          rescue Configure::Error
            @prompt.say(rescued.message)
            retry
          end
        end
      end
    end
  end
end
