# frozen_string_literal: true

require_relative "../test_helper"
require "fileutils"
require "pym/orchestrator/scope/files"
require "pym/shared_kernel/generic/unsupported_error"
require "tmpdir"

module PokaYokeMutation
  # A project in a temporary folder that a test fills with empty files, and the
  # files that Orchestrator::Scope::Files selects from it by patterns, or the refusal that it
  # ends the run with. +@parent+ is the folder, and +@root+ the project's root,
  # which is the folder unless the test makes it a folder inside.
  module ::ScopeFilesProject
    def setup
      super
      @parent = Dir.mktmpdir("pym-scope-files-")
      @root = @parent
    end

    def teardown
      FileUtils.remove_entry(@parent)
      super
    end

    # An empty file at +name+, under the temporary folder.
    def write(name)
      path = File.join(@parent, name)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "")
    end

    def selected(*patterns)
      Orchestrator::Scope::Files.new(@root, patterns).to_a
    end

    # The message of the refusal that +block+ ends the run with, which selects
    # the files of +patterns+ when no block is given.
    def refusal(*patterns, &block)
      block ||= -> { selected(*patterns) }
      assert_raises(SharedKernel::Generic::UnsupportedError, &block).message
    end
  end
end
