# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Cache
        class TemplateText < Data.define(:text, :instrumented)
          TEXT = ".text"
          private_constant(:TEXT)

          def self.original(file)
            File.binread(beside(file))
          end

          def self.beside(file)
            "#{file.delete_suffix(File.extname(file))}#{TEXT}"
          end

          def write(file)
            # The text goes beside the instrumented template, so that a hook
            # serves the instrumented template only for the text that it was
            # made from: a template edited after the orchestrator read it renders
            # its new text.
            File.binwrite(file, instrumented)
            File.binwrite(TemplateText.beside(file), text)
            nil
          end

          # @dynamic text, instrumented
        end
      end
    end
  end
end
