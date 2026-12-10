# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"
require "tmpdir"

module PokaYokeMutation
  # Checks how the stack check compares a frame's path, with a Windows path
  # separator passed in, because the suite also runs where there is none. The
  # separator Ruby has on the running system is File::ALT_SEPARATOR, nil
  # outside Windows. static_hits_test.rb checks the stack check through the
  # recorder.
  class StackTest < Minitest::Test
    parallelize_me!

    WINDOWS = "\\"
    private_constant(:WINDOWS)

    def folders
      @folders ||= []
    end

    def teardown
      Thread.current[:pym_paths] = nil
      Thread.current[:pym_result] = nil
      folders.each { |folder| FileUtils.remove_entry(folder) }
    end

    def file(source)
      folder = Dir.mktmpdir
      folders << folder
      path = File.join(folder, "Invoice.rb")
      File.write(path, source)
      path
    end

    def loading_during_load(separator)
      check = "module PokaYokeMutation; " \
        "ProjectProcess::Runtime::Stack.loading?(Thread.current[:pym_paths], #{separator.inspect}); end"
      path = file("Thread.current[:pym_result] = #{check}\n")
      Thread.current[:pym_paths] = Set.new(yield(path))
      load(path)
      Thread.current[:pym_result]
    end

    def test_a_path_that_differs_in_case_and_separator_is_found_on_windows
      found = loading_during_load(WINDOWS) do |path|
        SharedKernel::Protocol::Cache::PathKey.of_file(File.realpath(path).upcase.tr("/", WINDOWS), WINDOWS)
      end

      assert(found)
    end

    def test_a_path_that_differs_in_separator_is_not_found_with_no_separator
      # The paths are not run through PathKey.of_file, because on Windows
      # File.realpath accepts a backslash path and returns its forward-slash
      # form, which would match.
      found = loading_during_load(nil) { |path| [path.tr("/", WINDOWS)] }

      refute(found)
    end
  end
end
