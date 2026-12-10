# frozen_string_literal: true

require_relative "test_helper"
require "yaml"

# The user pages state pym's version in gem names and in the output of
# pym --version. Cutter writes the release's version into a line only when a
# declaration in .config/cutter.yml finds it, so a line that no declaration
# finds shows a version that the next release leaves behind.
class UserPageVersionsTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  # What Cutter accepts as a version, and the most bytes it reads for one.
  VERSION = /\A[0-9][0-9A-Za-z.+-]*\z/
  LONGEST = 256
  private_constant(:ROOT, :VERSION, :LONGEST)

  def test_each_line_of_a_user_page_that_states_the_version_is_found_by_a_declaration
    stating = user_pages.flat_map { |path| stating_lines(path) }
    declared = declarations.map { |declaration| [declaration[:path], found_line(declaration)] }

    assert_empty(stating - declared)
  end

  # Cutter writes one version into a line, so a line that states two leaves one
  # of them behind.
  def test_no_line_of_a_user_page_states_the_version_twice
    assert_empty(repeated(user_pages.flat_map { |path| stating_lines(path) }))
  end

  # Cutter writes one version into a line, so the second declaration that
  # finds a line leaves the version it describes behind.
  def test_no_two_declarations_find_the_same_line
    found = declarations.map { |declaration| [declaration[:path], found_line(declaration)] }

    assert_empty(repeated(found.select(&:last)))
  end

  # Cutter releases nothing from a commit where a declared file has no line its
  # declaration describes.
  def test_each_declaration_finds_a_line_that_states_the_version
    stated = declarations.to_h { |declaration| [declaration, stated_version(declaration)] }

    assert_equal(stated.transform_values { version }, stated)
  end

  private def version
    File.read(File.join(ROOT, "lib", "pym", "version.rb"))[/VERSION = "(.*)"/, 1]
  end

  private def repeated(items)
    items.tally.filter_map { |item, count| item if count > 1 }
  end

  private def user_pages
    Dir.glob("{README.md,docs/README.md,docs/{explanation,how-to,reference,tutorials}/*.md}", base: ROOT)
  end

  private def stating_lines(path)
    stated = /(?<![\d.])#{Regexp.escape(version)}(?!\d|\.\d)/
    all = lines(path)
    all.each_index.flat_map { |index| [[path, index]] * all[index].scan(stated).size }
  end

  private def declarations
    files = YAML.safe_load_file(File.join(ROOT, ".config", "cutter.yml"))["version-files"]
    files.filter_map { |file| file.transform_keys(&:to_sym) if file.key?("before") }
  end

  private def lines(path)
    File.readlines(File.join(ROOT, path), chomp: true)
  end

  private def stated_version(declaration)
    index = found_line(declaration)
    index && version_on(lines(declaration[:path])[index], declaration)
  end

  # The index of the line that Cutter reads the version from: the first line,
  # below the declaration's +below+ line when it has one, that holds the text
  # before, a version, and the text after.
  private def found_line(declaration)
    all = lines(declaration[:path])
    candidates(all, declaration[:below]).find { |index| version_on(all[index], declaration) }
  end

  private def candidates(all, below)
    return all.each_index unless below

    start = all.index { |line| line.lstrip.start_with?(below) }
    return [] unless start

    boundary = all[start][/\A[ \t]*/] + below[0, 1]
    all.each_index.drop(start + 1).take_while { |index| !all[index].start_with?(boundary) }
  end

  private def version_on(line, declaration)
    starts(line, declaration[:before]).each do |start|
      size = size_of(line, start, declaration[:after])
      return line[start, size] if size && size <= LONGEST && VERSION.match?(line[start, size])
    end
    nil
  end

  private def starts(line, before)
    return [0] if before.empty?

    line.size.times.filter_map { |at| at + before.size if line[at, before.size] == before }
  end

  private def size_of(line, start, after)
    return line.size - start if after.empty?

    line[start, after.size + LONGEST].to_s.index(after)
  end
end
