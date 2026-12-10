# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/usage_files")

# Checks that each file that the usage command writes from pym.usage.kdl for
# the gem to ship, the man page and the completion scripts, is the file that
# it writes now, and that the gem ships each one.
class UsageFilesTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  GEMSPEC = Gem::Specification.load(File.join(ROOT, "pym.gemspec"))
  private_constant(:ROOT, :GEMSPEC)

  def test_each_file_is_the_one_that_usage_writes_from_the_spec
    UsageFile::ALL.each do |file|
      assert_equal(
        file.text,
        File.read(File.join(ROOT, file.path), encoding: Encoding::UTF_8),
        "Run rake docs:usage_files to write #{file.path} again."
      )
    end
  end

  def test_no_file_holds_a_path_of_the_computer_that_wrote_it
    UsageFile::ALL.each { |file| refute_includes(file.text, ROOT, file.path) }
  end

  def test_the_gem_ships_each_file
    assert_empty(UsageFile::ALL.map(&:path) - GEMSPEC.files)
  end
end
