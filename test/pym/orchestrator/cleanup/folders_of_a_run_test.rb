# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/manual_clock")
require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/cleanup/limit"
require "pym/orchestrator/cleanup/temporary_folders"
require "pym/orchestrator/cli/verify/assembly"
require "pym/orchestrator/cli/verify/stages"
require "pym/orchestrator/isolation"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/launch_site"
require "pym/orchestrator/isolation/parent_folder"
require "pym/orchestrator/log"
require "stringio"

module PokaYokeMutation
  # Checks that each part of a run that makes a temporary folder makes it in the
  # set it is given, and deletes it from the set, so that the command can say
  # which folders a stopped run left.
  #
  # This class runs serially because its tests replace `FileUtils.remove_entry` and
  # `PokaYokeMutation::Orchestrator::Isolation::FreshProcesses.new`, which every thread shares.
  class FoldersOfARunTest < Minitest::Test
    include PipelineRun
    include SampleValues

    def setup
      super
      @folders = Orchestrator::Cleanup::TemporaryFolders.new
    end

    def test_the_verification_makes_the_cache_in_the_set_and_deletes_it_after_the_run
      during = nil
      pipeline_in_folders(Isolations.new(found:), made: -> { during = @folders.left })

      assert_equal([[@cache], [], false], [during, @folders.left, File.exist?(@cache)])
    end

    def test_the_cache_holds_the_instrumented_source_while_the_adapters_run
      source = nil
      pipeline_in_folders(Isolations.new(found:), made: -> { source = cached("lib/cart.rb") })

      assert_includes(source, "PokaYokeMutation::Active")
    end

    def test_a_signal_that_the_cleanup_could_not_outlast_leaves_the_cache_and_the_run_says_so
      isolations = Isolations.new(found:, raises: Interrupt)
      lines = StringIO.new
      assert_raises(Interrupt) { pipeline_in_folders(isolations, lines, made: expiring) }
      left = "Left the folder #{@cache}: a signal stopped pym before it deleted the folder.\n"

      assert_equal([left, true], [lines.string, File.exist?(@cache)])
    ensure
      FileUtils.remove_entry(@cache, true)
    end

    def test_a_signal_that_the_cleanup_outlasted_leaves_no_line
      isolations = Isolations.new(found:, raises: Interrupt)
      lines = StringIO.new
      assert_raises(Interrupt) { pipeline_in_folders(isolations, lines) }

      assert_equal(["", false], [lines.string, File.exist?(@cache)])
    end

    def test_an_error_that_is_no_signal_leaves_no_line_though_a_folder_is_left
      isolations = Isolations.new(found:, raises: RuntimeError)
      lines = StringIO.new
      assert_raises(RuntimeError) { pipeline_in_folders(isolations, lines, made: expiring) }

      assert_equal(["", true], [lines.string, File.exist?(@cache)])
    ensure
      FileUtils.remove_entry(@cache, true)
    end

    def test_a_standard_error_with_no_reader_does_not_change_the_signal_that_ends_the_run
      isolations = Isolations.new(found:, raises: Interrupt)
      closed = StringIO.new
      closed.define_singleton_method(:puts) { |*| raise(Errno::EPIPE) }

      assert_raises(Interrupt) { pipeline_in_folders(isolations, closed, made: expiring) }
    ensure
      FileUtils.remove_entry(@cache, true)
    end

    def test_a_fresh_run_folder_is_made_in_the_set_and_deleted_from_it
      folder = Orchestrator::Isolation::FreshFolder.made(folders: @folders)

      assert_equal([folder.path], @folders.left)

      folder.remove

      assert_empty(@folders.left)
    end

    def test_a_fresh_run_folder_that_cannot_be_deleted_is_told_in_the_log_and_not_left_again
      lines = StringIO.new
      folder = Orchestrator::Isolation::FreshFolder.made(log: Orchestrator::Log.new(lines, "warn"), folders: @folders)
      refused = -> (path, force = false) { force ? nil : raise(Errno::EACCES, path) }

      FileUtils.stub(:remove_entry, refused) { folder.remove }

      assert_equal([[], 1], [@folders.left, lines.string.lines.size])
    ensure
      FileUtils.remove_entry(folder.path, true)
    end

    def test_the_folder_of_a_launch_site_is_made_in_the_set_and_deleted_from_it
      site = Orchestrator::Isolation::LaunchSite.new(@folders)

      assert_equal([site.folder], @folders.left)

      site.remove

      assert_empty(@folders.left)
    end

    def test_the_folder_of_the_parent_is_deleted_from_the_set
      path = @folders.make("pym-fork-")

      Orchestrator::Isolation::ParentFolder.new(path, @folders).remove

      assert_empty(@folders.left)
    end

    # The text that the cache holds for the project's file at `path`.
    private def cached(path)
      File.binread(SharedKernel::Protocol::Cache.read(@cache).file(File.join(@root, path)))
    end

    # Makes the test's set of folders anew, with a cleanup limit, and gives
    # what starts the limit and lets it pass, for a run whose cleanup comes too
    # late to delete its folders.
    private def expiring
      clock = ManualClock.new
      limit = Orchestrator::Cleanup::Limit::Countdown.new(10, clock:)
      @folders = Orchestrator::Cleanup::TemporaryFolders.new(limit)
      -> { limit.start.then { clock.advance(10) } }
    end

    # Runs the pipeline that `pym verify` puts together, in the test's set of
    # folders, with the stand-ins of `isolations` in place of the fresh-process
    # adapters that it makes for the cache. Keeps the cache's path, and calls
    # `made` once both adapters are made.
    private def pipeline_in_folders(isolations, stderr = StringIO.new, made: -> {})
      adapters = isolations.adapters
      fresh = lambda do |cache, *, **|
        @cache = cache
        adapters.shift.tap { made.call if adapters.empty? }
      end
      assembly = Orchestrator::CLI::Verify::Assembly.new(project, env: {}, forks: false, pipeline: nil)
      log = Orchestrator::Log.new(stderr, "warn")
      folders = Orchestrator::Isolation::RunFolders.new(log:, set: @folders)
      Orchestrator::Isolation::FreshProcesses.stub(:new, fresh) { assembly.pipeline(config, @reporters, folders).call(config) }
    end
  end
end
