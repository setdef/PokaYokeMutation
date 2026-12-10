# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/markdown_readers")

# Checks that MarkdownReaders finds each Markdown file that a pattern in the
# repository's Ruby matches, and that FILES and FOLDERS don't cover. The names
# of the files are made up, since the same test reads the strings of this one.
class MarkdownReadersPatternsTest < Minitest::Test
  parallelize_me!

  MARKDOWN = [*MarkdownReaders.listed, "chapters/one.md", "docs/appendix-a.md"].freeze
  private_constant(:MARKDOWN)

  def faults(source, path = "test/a_test.rb", markdown: MARKDOWN)
    MarkdownReaders.faults([[path, source]], markdown)
  end

  def pattern(path, glob, file)
    "A string in #{path} is a pattern, #{glob}, that matches Markdown files that neither " \
      "MarkdownReaders::FILES nor FOLDERS lists, such as #{file}."
  end

  def test_a_pattern_that_matches_an_unlisted_file_is_a_fault
    assert_equal(
      [pattern("test/a_test.rb", "chapters/**/*.md", "chapters/one.md")],
      faults(%(Dir.glob("chapters/**/*.md")))
    )
  end

  def test_a_pattern_with_the_extension_among_braces_is_a_fault
    assert_equal(
      [pattern("test/a_test.rb", "chapters/*.{rb,md}", "chapters/one.md")],
      faults(%(Dir.glob("chapters/*.{rb,md}")))
    )
  end

  def test_a_name_built_by_interpolation_is_a_pattern
    assert_equal(
      [pattern("test/a_test.rb", "chapters/*.md", "chapters/one.md")],
      faults(%(File.read("chapters/\#{page}.md")))
    )
  end

  def test_a_pattern_in_a_command_is_found
    assert_equal(
      [pattern("test/a_test.rb", "chapters/*.md", "chapters/one.md")],
      faults(%(`cat chapters/\#{page}.md`))
    )
  end

  def test_a_pattern_is_resolved_from_the_folder_of_the_file
    path = "test/pym/a_test.rb"

    assert_equal(
      [pattern(path, "../../chapters/*.md", "chapters/one.md")],
      faults(%(Dir.glob(File.expand_path("../../chapters/*.md", __dir__))), path)
    )
  end

  def test_a_pattern_in_a_file_at_the_root_is_resolved_from_docs_too
    assert_equal(
      [pattern("Rakefile", "appendix*.md", "docs/appendix-a.md")],
      faults(%(Dir.glob("appendix*.md")), "Rakefile")
    )
  end

  def test_a_pattern_that_matches_only_listed_files_is_clear
    assert_empty(faults(%(Dir.glob("docs/reference/{pym-command,pym-config-kdl}.md"))))
  end

  def test_a_pattern_that_matches_only_files_in_a_listed_folder_is_clear
    markdown = [*MARKDOWN, "test/fixtures/sample_project/NOTES.md"]

    assert_empty(faults(%(Dir.glob("test/fixtures/**/*.md")), markdown:))
  end

  def test_a_pattern_without_the_extension_is_clear
    assert_empty(faults(%(Dir.glob("{chapters,lib}/**/*"))))
  end

  def test_a_pattern_that_matches_no_markdown_file_is_clear
    assert_empty(faults(%(Dir.glob("annexes/**/*.md"))))
  end
end
