# frozen_string_literal: true

require "json"
require_relative "../../../shared_kernel/generic/project_paths/file_name"
require_relative "../../events"
require_relative "../../pending"
require_relative "../../report_schema/project_file"
require_relative "../html_page"
require_relative "../mutation_report/red_rabbit_entry"
require_relative "../whole_run"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Report < WholeRun
          NOT_UTF8 = "the name of the file \"%<name>s\" isn't valid UTF-8, and the log holds only UTF-8 text"
          private_constant(:NOT_UTF8)

          def initialize(config:, root:, session:)
            super(config:, root:)
            @session = session
            @files = {}
          end

          def call(event)
            case event
            when Events::PlanReady then planned(event)
            when Events::RedRabbitTestCompleted then @session.tell(JSON.generate(entry(event.result).to_h))
            when Events::RunAborted then @session.close
            end
            super
          end

          private def quoting_test_files?
            true
          end

          private def planned(event)
            report = report_of(Pending.plan(event))
            unreadable = report.file_names.find { |name| !SharedKernel::Generic::ProjectPaths::FileName.utf8?(name) }
            if unreadable
              return @session.refuse(format(NOT_UTF8, name: SharedKernel::Generic::ProjectPaths::FileName.shown(unreadable)))
            end

            @session.open(HtmlPage.new(events: "events").call(report))
          end

          private def entry(result)
            name = result.red_rabbit.file
            file = @files[name] ||= ReportSchema::ProjectFile.new(name, texts[name])
            MutationReport::RedRabbitEntry.new(result, file)
          end

          private def finish(_results)
            @session.close
          end
        end
      end
    end
  end
end
