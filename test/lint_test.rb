# frozen_string_literal: true

require_relative "test_helper"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/shared/lint"
require "tmpdir"

# tasks/shared/lint.rb: a line is approved only when an +allow+ call names its
# file and its line number, and the lint fails on every other occurrence.
#
# This class runs serially because its tests capture standard output and standard error, which every thread shares.
class LintTest < Minitest::Test
  PATTERN = /\buntyped\b/
  private_constant(:PATTERN)

  def test_an_allowance_approves_the_line_it_names_and_no_other
    in_folder do |folder|
      file = write(folder, "a.rbs", "untyped\n" * 3)
      lint = exceptions(folder, %(allow(#{file.inspect}, reason: "r", line: 2)))

      assert_equal(["  #{file}:1: untyped", "  #{file}:3: untyped"], lint.violations(glob: file, pattern: PATTERN))
    end
  end

  # An allowance for line 1 approves no line that starts with the digit 1.
  def test_an_allowance_for_a_line_does_not_approve_a_line_that_starts_with_its_number
    in_folder do |folder|
      file = write(folder, "a.rbs", "untyped\n" * 12)
      lint = exceptions(folder, %(allow(#{file.inspect}, reason: "r", line: 1)))

      found = lint.violations(glob: file, pattern: PATTERN)

      assert_equal((2..12).map { |number| "  #{file}:#{number}: untyped" }, found)
    end
  end

  def test_an_allowance_for_several_lines_approves_each
    in_folder do |folder|
      file = write(folder, "a.rbs", "untyped\n" * 4)
      lint = exceptions(folder, %(allow(#{file.inspect}, reason: "r", lines: [1, 4], lint: "untyped")))

      assert_equal(["  #{file}:2: untyped", "  #{file}:3: untyped"], lint.violations(glob: file, pattern: PATTERN))
      assert_equal(["#{file}:1", "#{file}:4"], lint.to_a)
    end
  end

  def test_a_line_the_reject_pattern_matches_is_no_occurrence
    in_folder do |folder|
      file = write(folder, "a.rbs", "# untyped\nuntyped\n")
      lint = exceptions(folder, "")

      assert_equal(["  #{file}:2: untyped"], lint.violations(glob: file, pattern: PATTERN, reject_pattern: /^#/))
    end
  end

  def test_a_file_in_a_target_folder_is_not_scanned
    in_folder do |folder|
      write(folder, "target/a.rbs", "untyped\n")
      lint = exceptions(folder, "")

      assert_empty(lint.violations(glob: File.join(folder, "**", "*.rbs"), pattern: PATTERN))
    end
  end

  def test_an_unapproved_occurrence_aborts_with_the_message
    in_folder do |folder|
      file = write(folder, "a.rbs", "untyped\n")
      lint = exceptions(folder, "")
      _, error = capture_io { assert_raises(SystemExit) { enforce(lint, file) } }

      assert_includes(error, "Unapproved 'untyped' found:\n  #{file}:1: untyped\n\nAdd to exceptions.rb with")
    end
  end

  def test_no_unapproved_occurrence_says_so
    in_folder do |folder|
      file = write(folder, "a.rbs", "untyped\n")
      lint = exceptions(folder, %(allow(#{file.inspect}, reason: "r", line: 1)))
      output, = capture_io { enforce(lint, file) }

      assert_equal("✅ No unapproved 'untyped' found\n", output)
    end
  end

  def test_load_reads_the_file_it_is_given
    in_folder do |folder|
      path = write(folder, "exceptions.rb", %(allow("a.rbs", reason: "r", line: 7)))

      assert_equal(["a.rbs:7"], Lint.load(path).to_a)
    end
  end

  private def enforce(lint, file)
    lint.enforce!(glob: file, pattern: PATTERN, violation_name: "'untyped'")
  end

  private def exceptions(folder, source)
    Lint.load(write(folder, "exceptions.rb", source))
  end

  private def write(folder, name, text)
    path = File.join(folder, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
    path
  end

  # Yields the folder under the name a glob gives it. On Windows a temporary folder can arrive under an 8.3 short name,
  # such as RUNNER~1, while a glob lists its files under the long name, so the short name never matches an allowance.
  private def in_folder
    Dir.mktmpdir("pym-lint-") { |folder| yield(Dir.glob(folder).first) }
  end
end
