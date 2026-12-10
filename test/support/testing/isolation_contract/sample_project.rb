# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/verification/red_rabbit"
require "pym/shared_kernel/verification/red_rabbit_test"
require "tmpdir"
require_relative "sample_library"
require_relative "sample_suite"

module PokaYokeMutation
  module Testing
    module IsolationContract
      # The sample Minitest project of one contract test, in a new folder, and the
      # cache of its instrumented library, in another: the library of
      # `SampleLibrary`, and the helper and tests of `SampleSuite`.
      class SampleProject
        HARMLESS = 2
        TIME_LIMIT_MS = 30_000
        public_constant(:HARMLESS, :TIME_LIMIT_MS)

        attr_reader :root, :cache

        def self.open(static:)
          sample = new(static)
          begin
            yield(sample)
          ensure
            sample.remove
          end
        end

        def self.id(name)
          "#{SampleSuite::CLASS}#test_#{name}"
        end

        def self.red_rabbit(id)
          SharedKernel::Verification::RedRabbit.new(
            id:,
            file: SampleLibrary::PATH,
            construct_name: "BooleanLiteral",
            start_offset: 0,
            end_offset: 1,
            replacement: "m"
          )
        end

        def self.write(path, source)
          FileUtils.mkdir_p(File.dirname(path))
          File.binwrite(path, source)
        end

        def initialize(static)
          @static = static
          @root = Dir.mktmpdir("pym-sample-")
          @cache = Dir.mktmpdir("pym-cache-")
          write
        end

        def run(red_rabbit_id, *names, timeout_ms: TIME_LIMIT_MS)
          poka_yoke_ids = names.map { |name| SampleProject.id(name) }
          # The last test only, so a result shows whether the adapter copied
          # the run's covering tests or took the tests it ran.
          SharedKernel::Verification::RedRabbitTest.new(
            red_rabbit: SampleProject.red_rabbit(red_rabbit_id),
            static: @static,
            poka_yoke_ids:,
            controls: poka_yoke_ids.last(1),
            timeout_ms:
          )
        end

        def hanging_runs
          # One run hangs, and the other fails once the hanging one has
          # recorded its process, so a run is still going at the first
          # result.
          [run(10, :records_and_hangs), run(11, :fails_once_another_recorded)]
        end

        def runs(ids, name)
          ids.map { |id| run(id, name) }
        end

        def state_batches
          [[run(SampleSuite::CHANGER, :changes_state)], SampleSuite::CHECKS.map { |check, id| run(id, check) }]
        end

        def remove
          [@root, @cache].each { |folder| FileUtils.remove_entry(folder) }
        end

        private def write
          library = File.join(@root, SampleLibrary::PATH)
          files(library).each { |path, source| SampleProject.write(path, source) }
          FileUtils.mkdir_p(File.join(@root, "pids"))
          SharedKernel::Protocol::Cache.write(@cache, { library => SampleLibrary::INSTRUMENTED })
        end

        private def files(library)
          poka_yokes = File.join(@root, "test")
          {
            library => SampleLibrary::SOURCE,
            File.join(poka_yokes, "test_helper.rb") => SampleSuite::HELPER,
            File.join(poka_yokes, "sample_test.rb") => SampleSuite::TESTS,
          }
        end
      end
    end
  end
end
