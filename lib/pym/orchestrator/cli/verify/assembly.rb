# frozen_string_literal: true

require_relative("../../reporters/json_scope")
require_relative("../../test_runner_advice")
require_relative("../choices")
require_relative("../terminal/console")
require_relative("isolations")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Assembly
          def initialize(project, env:, forks:, pipeline:)
            @project = project
            @env = env
            @forks = forks
            @pipeline = pipeline
          end

          def call(config, streams, color)
            prepare(config)
            log = Terminal::Console.new(streams.stderr).log(config.log_level, color)
            folders = Cleanup::TemporaryFolders.new
            reporters = reporting(config, log, folders).reporters(streams, color)
            verify(Scope::Templates::LeftOut.new(config, root).config(log), pipeline(reporters, log, folders))
          end

          def prepare(config)
            # Prism and refract cost most of the command's start-up, and only a verification uses
            # them, so `pym --version` and `pym help` don't load them.
            require_relative("stages")
            # Joined before the verification starts any process, so that every process is in the
            # job.
            SharedKernel::Generic::Processes::Job::SYSTEM.join
            Choices::TEST_RUNNERS.check([config.test_runner])
          end

          def reporting(config, log, folders)
            Reporting.new(config, root, dashboard(config, log), Reporters::LiveLog::Session.for(@env, folders:, log:))
          end

          def pipeline(reporters, log, set)
            folders = Isolation::RunFolders.new(log:, set:)
            isolations = Isolations.new(@project, forks: @forks, advice: TestRunnerAdvice, folders:)
            preparing = Preparing.new(@project, log, advice: TestRunnerAdvice, parser: SharedKernel::LanguageConstructs::Syntax::PARSER)
            reporters = [*reporters, Cleanup::LeftFolders.new(set, log)]
            (@pipeline || Verification).new(isolations, reporters, preparing:, log:)
          end

          def root
            @project.root
          end

          private def verify(config, verification)
            Reporters::JsonScope.new(config, root).refuse
            verification.call(config)
          end

          private def dashboard(config, log)
            delivery = Reporters::Dashboard::Delivery.new(config, @env)
            upload = Reporters::Dashboard::Upload.from(@env, log:)
            Reporters::Dashboard::Report.new(config:, root:, delivery:, log:, upload:)
          end
        end
      end
    end
  end
end
