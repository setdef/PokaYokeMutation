# frozen_string_literal: true

require_relative("choosing")
require_relative("config_writer")
require_relative("quiet")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Run
          def initialize(streams:, root:, prompt:)
            @streams = streams
            @root = root
            @prompt = prompt
          end

          def call(options:)
            written(options) { |defaults| @prompt.interactive? ? asking(defaults) : Quiet.new(defaults) }
          end

          def without_questions(options:)
            written(options) { |defaults| Quiet.new(defaults) }
          end

          private def written(options)
            writer = ConfigWriter.new(@root).tap(&:refuse_existing)
            choice = Choosing.new(@root, options)
            answers = choice.answers(yield(choice.defaults))
            tell(writer.write(answers), answers)
            0
          end

          private def asking(defaults)
            # Asking checks each answer as pym verify checks an option, which loads Prism, so a
            # command that asks nothing leaves Prism unloaded.
            require_relative("asking")
            Asking.new(@prompt, @root, defaults)
          end

          private def tell(name, answers)
            @streams.stdout.puts(
              "Wrote #{name}, with #{answers.description}. " \
                "Every other option has its default, and pym verify reads the file."
            )
          end
        end
      end
    end
  end
end
