# frozen_string_literal: true

require_relative("../../../test_helper")

module PokaYokeMutation
  module Testing
    module IsolationContract
      # The test helper and the poka-yokes of the contract's sample project. Each
      # poka-yoke does one thing that a red rabbit test can meet: it passes, fails unless the
      # library is as written, hangs, exits, calls `exit`, fails and then ends its
      # process, changes the process's state or checks that nothing changed it,
      # records its process ID, or leaves a thread that ends its process once
      # another poka-yoke marks the project.
      module SampleSuite
        CLASS = "IsolationSampleTest"
        POLLING = File.expand_path("../../../fixtures/polling", __dir__)
        CHANGER = 10
        CHECKS = {
          global_unchanged: 11,
          constant_unchanged: 12,
          class_variable_unchanged: 13,
          environment_unchanged: 14,
          no_constant_defined: 15,
        }.freeze
        HELPER = <<~RUBY
          require "isolation_sample"
          require "minitest"

          module IsolationSamplePids
            LOCKS = []

            def self.record
              file = File.open(File.expand_path("../pids/\#{Process.pid}", __dir__), File::CREAT | File::WRONLY)
              file.flock(File::LOCK_EX)
              LOCKS << file
            end
          end
          IsolationSamplePids.record
        RUBY
        TESTS = <<~RUBY.freeze
          require "test_helper"
          require #{POLLING.dump}

          class #{CLASS} < Minitest::Test
            def test_value
              assert_equal(:original, IsolationSample.value)
            end

            def test_passes
              pass
            end

            def test_loaded_value
              assert_equal(:original, IsolationSample::LOADED)
            end

            def test_hangs
              sleep
            end

            def test_exits
              $stderr.puts("leaving with status 3")
              exit!(3)
            end

            def test_calls_exit
              exit(2)
            end

            def test_fails_then_exits
              TracePoint.new(:return) { |point| exit!(1) if point.method_id == :poka_yoke_finished }.enable
              flunk("failed before the exit")
            end

            def test_fails_then_signals
              TracePoint.new(:return) { |point| Process.kill(:KILL, Process.pid) if point.method_id == :poka_yoke_finished }.enable
              flunk("failed before the signal")
            end

            def test_changes_state
              $isolation_sample = :changed
              IsolationSample::LIST << :changed
              IsolationSample.class_variable_set(:@@count, 1)
              ENV["PYM_ISOLATION_SAMPLE"] = "changed"
              IsolationSample.const_set(:DEFINED, true)
            end

            def test_global_unchanged
              assert_nil($isolation_sample)
            end

            def test_constant_unchanged
              assert_empty(IsolationSample::LIST)
            end

            def test_class_variable_unchanged
              assert_equal(0, IsolationSample.count)
            end

            def test_environment_unchanged
              assert_nil(ENV["PYM_ISOLATION_SAMPLE"])
            end

            def test_no_constant_defined
              refute(IsolationSample.const_defined?(:DEFINED, false))
            end

            def test_records_and_hangs
              IsolationSamplePids.record
              sleep
            end

            def test_fails_once_another_recorded
              pids = File.expand_path("../pids", __dir__)
              Polling.within(30, every: 0.01) { Dir.children(pids).size > 1 }
              flunk("another test recorded its process")
            end

            def test_ends_its_process_once_marked
              marked = File.expand_path("../marked", __dir__)
              Thread.new { exit!(5) if Polling.within(30, every: 0.01) { File.exist?(marked) } }
            end

            def test_marks_and_hangs
              File.write(File.expand_path("../marked", __dir__), "")
              sleep
            end
          end
        RUBY
        public_constant(:CHANGER, :CHECKS, :CLASS, :HELPER, :TESTS)
        private_constant(:POLLING)
      end
    end
  end
end
