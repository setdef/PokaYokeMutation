# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/live_log/browser"

module PokaYokeMutation
  # Checks which program opens the report on each system, and how it starts:
  # with the file as one argument, in a group of its own, with no input or
  # output, and with nobody waiting for it.
  class LiveLogBrowserTest < Minitest::Test
    parallelize_me!

    Browser = Orchestrator::Reporters::LiveLog::Browser
    PATH = "C:/Users/ada/AppData/Local/Temp/pym-report-1/open.html"
    private_constant(:Browser, :PATH)

    # Stands in for Process: records what it starts and waits for.
    class Processes
      attr_reader :spawned, :waited

      def initialize(failure = nil)
        @failure = failure
        @spawned = []
        @waited = []
      end

      def spawn(env, *words)
        raise(@failure) if @failure

        @spawned << [env, *words]
        4242
      end

      def wait(pid, flags = 0)
        @waited << [pid, flags]

        nil
      end

      def kill(_signal, _pid)
        1
      end
    end

    def opened(host_os, environment = {})
      processes = Processes.new
      Browser.for(environment.transform_keys(&:to_s), host_os:, process: processes).open(PATH)
      processes.spawned.first
    end

    def words(spawned)
      spawned[1..-2]
    end

    def test_macos_opens_the_file_with_open
      assert_equal(["/usr/bin/open", PATH], words(opened("darwin24")))
    end

    def test_windows_hands_the_file_to_the_shell_through_explorer_with_backslashes
      windows = opened("mingw32", { SystemRoot: "D:/Windows" })

      assert_equal(["D:/Windows/explorer.exe", PATH.tr("/", "\\")], words(windows))
    end

    def test_windows_with_no_system_root_finds_explorer_in_the_usual_folder
      assert_equal("C:/Windows/explorer.exe", words(opened("mswin64")).first)
    end

    def test_every_other_system_opens_the_file_with_xdg_open
      %w[linux-gnu freebsd14].each { |host_os| assert_equal(["xdg-open", PATH], words(opened(host_os))) }
    end

    def test_the_program_gets_no_input_or_output_and_a_group_of_its_own
      options = opened("linux-gnu").last

      assert_equal([File::NULL] * 3, options.values_at(:in, :out, :err))
      assert(options.fetch(:pgroup) { options[:new_pgroup] })
    end

    def test_the_program_gets_no_key_of_the_dashboard
      assert_includes(opened("linux-gnu").first, "STRYKER_DASHBOARD_API_KEY")
    end

    def test_a_program_that_cannot_start_gives_what_went_wrong
      browser = Browser.for({}, host_os: "linux-gnu", process: Processes.new(Errno::ENOENT.new("xdg-open")))

      assert_equal("xdg-open couldn't be run: No such file or directory - xdg-open", browser.open(PATH))
    end

    def test_a_program_that_starts_gives_nothing_and_is_reaped_without_waiting
      processes = Processes.new
      browser = Browser.for({}, host_os: "linux-gnu", process: processes)

      assert_nil(browser.open(PATH))
      browser.forget

      assert_equal([[4242, Process::WNOHANG]], processes.waited)
    end

    def test_nothing_is_reaped_before_a_program_starts
      processes = Processes.new
      Browser.for({}, host_os: "linux-gnu", process: processes).forget

      assert_empty(processes.waited)
    end

    def test_a_program_that_was_reaped_already_raises_nothing
      processes = Processes.new
      processes.define_singleton_method(:wait) { |_pid, _flags| raise(Errno::ECHILD) }
      browser = Browser.for({}, host_os: "linux-gnu", process: processes)
      browser.open(PATH)

      assert_nil(browser.forget)
    end
  end
end
