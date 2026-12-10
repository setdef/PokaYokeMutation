# frozen_string_literal: true

require_relative "../test_helper"
require_relative "child_run"
require_relative "run_progress"
require "fileutils"
require "tmpdir"

# A bare origin and a clone of it, both in the system's temporary folder, with
# the git commands to make commits in the clone and read the origin. The tests
# put git hooks and stand-in commands in these folders, so they are where a
# program may run from, which a folder that the system keeps in memory may
# forbid. The clone is on trunk, with one commit. Nothing reaches the network.
#
# The first test that needs the pair makes it with git, and every test after
# it gets a copy, because each run of git is a process, and a process takes
# long to start on Windows.
module ScratchClone
  # None of the computer's own git configuration (a CI runner has no identity,
  # and git on Windows converts line endings), and an identity for the commits
  # git itself makes, such as a revert. Git run from a hook sets the variables
  # that point at the repository being committed to, which would send a
  # command here to that repository's index.
  GIT_ENV = {
    GIT_INDEX_FILE: nil,
    GIT_DIR: nil,
    GIT_WORK_TREE: nil,
    GIT_PREFIX: nil,
    GIT_CONFIG_GLOBAL: File::NULL,
    GIT_CONFIG_SYSTEM: File::NULL,
    GIT_AUTHOR_NAME: "t",
    GIT_AUTHOR_EMAIL: "t@example.com",
    GIT_COMMITTER_NAME: "t",
    GIT_COMMITTER_EMAIL: "t@example.com",
  }.freeze
  # The git program that the tests run, found in the folder git reports as the
  # one that holds its programs, so that a test runs git itself and the
  # identity it expects is the one the test or the script gives, whatever
  # other program is called git on the PATH.
  GIT_PROGRAM = File.join(`git --exec-path`.chomp, "git#{RbConfig::CONFIG['EXEEXT']}").freeze
  private_constant(:GIT_ENV, :GIT_PROGRAM)

  # The origin and the clone that the first test made, kept for the tests
  # after it. A clone's configuration holds the path of its origin, so a copy
  # of the clone names the origin of the test that made the original until its
  # configuration is changed.
  class Base
    def initialize
      @lock = Mutex.new
      @folder = nil
      @origin = nil
    end

    # Makes the pair in +folder+ with the block, for the first test, and
    # copies it there for every test after. A test that waits while another
    # makes or copies its pair isn't charged for it, and the work needs no
    # bound of the test's: git's commands have the bound of their progress
    # (see ScratchClone#run_progress), and a copy ends once it has copied the
    # pair's files. So the test's bound stops for all of it.
    def in(folder, origin)
      TimeBound.unbounded do
        @lock.synchronize do
          if @folder
            copy_to(folder, origin)
          else
            yield
            keep(folder, origin)
          end
        end
      end
    end

    private def keep(folder, origin)
      @folder = Dir.mktmpdir("scratch-clone-base")
      @origin = origin
      FileUtils.cp_r(File.join(folder, "."), @folder)
      at_exit { FileUtils.remove_entry(@folder) }
    end

    private def copy_to(folder, origin)
      FileUtils.cp_r(File.join(@folder, "."), folder)
      config = File.join(folder, "work", ".git", "config")
      text = File.binread(config)
      raise(KeyError, "The clone's configuration doesn't hold #{@origin}.") unless text.include?(@origin)

      File.binwrite(config, text.gsub(@origin) { origin })
    end
  end
  private_constant(:Base)

  BASE = Base.new
  private_constant(:BASE)

  def setup
    super
    @dir = Dir.mktmpdir("scratch-clone")
    @origin = File.join(@dir, "origin.git")
    @work = File.join(@dir, "work")
    BASE.in(@dir, @origin) { make_clone }
  end

  def teardown
    FileUtils.remove_entry(@dir)
    super
  end

  def make_clone
    git(@dir, "init", "--quiet", "--bare", "--initial-branch=trunk", @origin)
    git(@dir, "clone", "--quiet", @origin, @work)
    git(@work, "checkout", "--quiet", "-b", "trunk")
    commit("base", "base.txt", "base\n")
  end

  def commit(message, path, text)
    FileUtils.mkdir_p(File.dirname(File.join(@work, path)))
    File.write(File.join(@work, path), text)
    git(@work, "add", "--all")
    git(@work, "-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "--quiet", "-m", message)
    git(@work, "rev-parse", "HEAD").strip
  end

  def origin_head
    git(@dir, "--git-dir", @origin, "rev-parse", "trunk").strip
  end

  def git(dir, *args)
    out, status = ChildRun.capture2e(variables(GIT_ENV), git_program, *args, chdir: dir, progress: run_progress)
    flunk("git #{args.join(' ')}: #{out}") unless status.success?

    out
  end

  # The bound of a wait for a process that a test starts in the pair: how long
  # the process goes without changing a file in the pair, in place of how long
  # the test has taken in all. A test starts a dozen processes, and on a busy
  # Windows computer each takes seconds to start, so the sum of the waits passes
  # the test's bound where no process has stopped.
  def run_progress
    RunProgress.new([@dir])
  end

  def git_program
    GIT_PROGRAM
  end

  # Environment variables for a subprocess, from hashes whose keys are symbols
  # or strings, since a process takes only names as strings.
  def variables(*hashes)
    hashes.reduce(:merge).transform_keys(&:to_s)
  end
end
