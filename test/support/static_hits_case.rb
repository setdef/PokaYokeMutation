# frozen_string_literal: true

require_relative("../test_helper")
require "pym/project_process/runtime"
require "tmpdir"

module PokaYokeMutation
  # What the tests of static hits share. The files that load in them record
  # through Thread.current[:pym_recorder], which each test sets to a
  # recorder of its own, and keep a block for later in
  # Thread.current[:pym_later].
  class ::StaticHitsCase < Minitest::Test
    def recorder
      @recorder ||= ProjectProcess::Runtime::Recorder.new
    end

    def folders
      @folders ||= []
    end

    def setup
      Thread.current[:pym_recorder] = recorder
      recorder.poka_yoke_started(:first)
    end

    def teardown
      Thread.current[:pym_recorder] = nil
      Thread.current[:pym_later] = nil
      folders.each { |folder| FileUtils.remove_entry(folder) }
    end

    # The path of a file in a new folder that holds +source+. On macOS the path
    # holds a symbolic link, /var, which a loaded file's frames show resolved.
    def file(source)
      folder = Dir.mktmpdir
      folders << folder
      path = File.join(folder, "invoice.rb")
      File.write(path, source)
      path
    end

    def hit(*ids)
      "Thread.current[:pym_recorder].record(#{ids})"
    end

    def load_recorded(path)
      recorder.load_began(path)
      load(path)
    end

    def later
      Thread.current[:pym_later].call
    end

    def buckets
      [recorder.static, recorder.poka_yokes[:first]]
    end
  end
end
