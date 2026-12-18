# frozen_string_literal: true

require("etc")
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
            reporters = [
              *reporting(config, log, folders).reporters(streams, color),
              Reporters::UnwrittenLogs.new(config.reporters, log),
            ]
            verify(config, pipeline(config, reporters, Isolation::RunFolders.new(log:, set: folders)))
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
            session = Reporters::LiveLog::Session.for(@env, folders:, log:)
            Reporting.new(config, root, env: @env, log:, session:)
          end

          def pipeline(config, reporters, folders)
            log = folders.log
            limits = Isolation::WorkerLimits.new(Etc.nprocessors, config.max_test_runner_reuse)
            isolations = Isolations.new(@project, forks: @forks, folders:, limits:)
            reporters = [*reporters, Cleanup::LeftFolders.new(folders.set, log)]
            (@pipeline || Verification).new(isolations, reporters, preparing: preparing(log), log:)
          end

          def root
            @project.root
          end

          private def verify(config, verification)
            Reporters::JsonScope.new(config, root).refuse
            verification.call(config)
          end

          private def preparing(log)
            Preparing.new(@project, log, advice: TestRunnerAdvice, parser: SharedKernel::LanguageConstructs::Syntax::PARSER)
          end
        end
      end
    end
  end
end
