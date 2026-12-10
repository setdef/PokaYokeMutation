# frozen_string_literal: true

require_relative("../test_helper")

# Takes the permission to read a file away from the account that runs the
# tests, in the way the system keeps it. On Linux and macOS the file's mode
# keeps it. On Windows a mode changes nothing but the read-only attribute,
# and `File.readable?` answers true whatever the file's access control list
# says, so the list keeps it, and an entry that denies the read to everyone
# takes it away. A process that runs as root reads every file whatever its
# mode, so the tests that use this need an account that isn't root: where the
# account is root, the first use ends the suite with a message that says so,
# since every test that uses it would otherwise fail on its own, and wrongly.
#
# A test gives the permission back when it ends, by including GivenBack. A file
# that stays unreadable can't be deleted by whoever cleans up a run's workspace.
module UnreadableFile
  EVERYONE = "*S-1-1-0"
  NON_ROOT_NEEDED = "The tests of unreadable files need an account that isn't root, because root reads every file " \
    "whatever its mode. Run the suite as another account."
  private_constant(:EVERYONE, :NON_ROOT_NEEDED)

  def self.make(path, root: root?)
    abort(NON_ROOT_NEEDED) if root
    return File.chmod(0, path) unless Gem.win_platform?

    icacls(path, "/deny", "#{EVERYONE}:(R)")
  end

  # Gives the account the permission that `make` took: the mode of a new file on Linux and macOS, and on Windows
  # no entry that denies the read to everyone.
  def self.give_back(path)
    return File.chmod(0o644, path) unless Gem.win_platform?

    icacls(path, "/remove:d", EVERYONE)
  end

  def self.icacls(path, *)
    return if system("icacls", path, *, out: File::NULL)

    raise(SystemCallError, "icacls refused #{path}")
  end
  private_class_method(:icacls)

  def self.root?
    !Gem.win_platform? && Process.uid.zero?
  end
  private_class_method(:root?)

  # Included in a test class, it makes the files of `make_unreadable` readable again after the test, whether the test
  # passes, fails, is interrupted by a signal, or deletes a file itself.
  module GivenBack
    def make_unreadable(path)
      UnreadableFile.make(path)
      made_unreadable << path
    end

    # Before the test's own teardown, which may delete the files.
    def before_teardown
      give_back
      super
    end

    # Minitest passes a signal through without running the teardown hooks, so `run` gives the permission back
    # as well. After a teardown that gave it back, the list is empty, so this can't raise in place of the result.
    def run
      super
    ensure
      give_back
    end

    # Every path gets its turn, and the first refusal is raised after the others have had theirs, so a path that
    # the system won't change can't keep the other paths unreadable. Minitest records the refusal that the
    # teardown raises as an error of the test.
    private def give_back
      refusals = made_unreadable.shift(made_unreadable.size).filter_map { |path| given_back_or_refused(path) }
      raise(refusals.first) unless refusals.empty?
    end

    private def given_back_or_refused(path)
      UnreadableFile.give_back(path) if File.exist?(path)
      nil
    rescue SystemCallError => e
      e
    end

    private def made_unreadable
      @made_unreadable ||= []
    end
  end
end
