# frozen_string_literal: true

require_relative("../test_helper")
require "delegate"
require "fileutils"
require "pym/orchestrator/cleanup/temporary_folders"

module PokaYokeMutation
  # A stand-in for the temporary folders of the code under test. It notes each
  # folder that the code under test makes through it, so that a test looks for
  # the folders that this code left, and for no other code's. The block runs
  # as each folder is made, as a signal that arrives then would.
  class ::NotedFolders < SimpleDelegator
    def initialize(&made)
      super(Orchestrator::Cleanup::TemporaryFolders.new)
      @noted = []
      @made = made
    end

    def make(prefix)
      __getobj__.make(prefix).tap do |path|
        @noted << path
        @made&.call
      end
    end

    def remaining
      @noted.select { |path| File.exist?(path) }
    end

    def remove_remaining
      remaining.each { |path| FileUtils.remove_entry(path, true) }
    end
  end
end
