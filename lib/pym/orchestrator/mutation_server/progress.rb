# frozen_string_literal: true

require_relative "../events"
require_relative "../report_schema/project_file"
require_relative "../report_schema/red_rabbit_document"
require_relative "file_key"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Progress
        METHOD = "reportMutationTestProgress"
        private_constant(:METHOD)

        def initialize(outbox)
          @outbox = outbox
          @files = {}
        end

        def call(event)
          case event
          when Events::SourcesRead then read(event.texts)
          when Events::RedRabbitTestCompleted then tell(event.result)
          end
        end

        private def read(texts)
          # Before the green rabbit test, so that a file whose name can't be
          # written in JSON stops the verification before the poka-yokes take
          # their time.
          @files = texts.to_h { |name, text| [name, [FileKey.of(name), ReportSchema::ProjectFile.new(name, text)]] }
        end

        private def tell(result)
          red_rabbit = result.red_rabbit
          key, file = @files[red_rabbit.file]
          document = ReportSchema::RedRabbitDocument.new(result, red_rabbit.location_in(file)).to_h
          @outbox.deliver({ jsonrpc: "2.0", method: METHOD, params: { files: { key => { mutants: [document] } } } })
        end
      end
    end
  end
end
