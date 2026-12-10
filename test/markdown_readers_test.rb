# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/markdown_readers")

# Checks that MarkdownReaders lists every Markdown file that a string of the
# repository's Ruby is a path to, and every check of the gate.
class MarkdownReadersTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  # The files that FILES lists, and others that it doesn't.
  MARKDOWN = (MarkdownReaders::FILES.keys.map(&:to_s) + %w[
    docs/guide.md
    notes.md
    test/notes.md
    docs/contributors/steps.md
    test/pym/steps.md
    packaging/steps.md
    docs/pages.md
    packaging/pages.md
  ]).freeze
  private_constant(:ROOT, :MARKDOWN)

  def faults(source, path = "test/a_test.rb", markdown: MARKDOWN)
    MarkdownReaders.faults([[path, source]], markdown)
  end

  def unlisted(path, file)
    "A string in #{path} is a path to #{file}, which neither MarkdownReaders::FILES nor FOLDERS lists."
  end

  def test_a_listed_file_from_the_root_is_clear
    assert_empty(faults(%(File.read("docs/reference/pym-config-kdl.md"))))
  end

  def test_an_unlisted_file_is_a_fault
    assert_equal([unlisted("test/a_test.rb", "docs/guide.md")], faults(%(File.read("docs/guide.md"))))
  end

  def test_a_path_from_the_folder_of_the_file_is_resolved_from_there
    path = "test/pym/a_test.rb"

    assert_equal([unlisted(path, "docs/guide.md")], faults(%(File.expand_path("../../docs/guide.md", __dir__)), path))
  end

  def test_a_file_in_the_folder_of_the_file_is_the_one_its_name_is_a_path_to
    path = "test/pym/a_test.rb"

    assert_equal([unlisted(path, "test/pym/steps.md")], faults(%(File.join(__dir__, "steps.md")), path))
  end

  def test_a_path_from_docs_is_resolved_from_there
    assert_equal([unlisted("test/a_test.rb", "docs/pages.md")], faults(%(DocSnippets.of("pages.md"))))
  end

  def test_a_path_that_two_folders_resolve_must_be_listed_for_both
    expected = [unlisted("test/a_test.rb", "notes.md"), unlisted("test/a_test.rb", "test/notes.md")]

    assert_equal(expected, faults(%(File.read("notes.md"))))
  end

  def test_a_path_whose_start_is_built_from_parts_is_resolved_by_its_end
    source = %(File.read("\#{root}/packaging/steps.md"))

    assert_equal([unlisted("test/a_test.rb", "packaging/steps.md")], faults(source))
  end

  def test_the_longest_end_that_any_file_has_wins
    markdown = [*MARKDOWN, "guide.md"]

    assert_equal([unlisted("test/a_test.rb", "docs/guide.md")], faults(%("x/docs/guide.md"), markdown:))
  end

  def test_a_path_that_no_markdown_file_ends_with_is_clear
    assert_empty(faults(%(File.read("missing.md"))))
  end

  def test_a_comment_is_clear
    assert_empty(faults(%(# Reads docs/guide.md.\nx = 1\n)))
  end

  def test_a_web_address_is_clear
    assert_empty(faults(%(PAGE = "https://example.com/blob/trunk/docs/guide.md"\n)))
  end

  def test_paths_in_a_heredoc_in_a_command_and_in_an_interpolated_string_are_found
    source = %(a = <<~TEXT\n  docs/guide.md\nTEXT\nb = "\#{a} notes.md"\n`cat docs/contributors/steps.md`\n)

    assert_equal(4, faults(source).size)
  end

  def test_a_file_in_a_listed_folder_is_clear
    markdown = [*MARKDOWN, "test/fixtures/sample_project/NOTES.md"]

    assert_empty(faults(%(File.read("test/fixtures/sample_project/NOTES.md")), markdown:))
  end

  def test_a_listed_file_that_the_repository_does_not_hold_is_a_fault
    assert_equal(
      ["MarkdownReaders::FILES lists docs/how-to/verify-a-rails-app.md, which the repository doesn't hold."],
      faults("", markdown: MARKDOWN - ["docs/how-to/verify-a-rails-app.md"])
    )
  end

  def test_a_listed_file_is_read
    assert(MarkdownReaders.read?("docs/how-to/verify-a-rails-app.md"))
  end

  def test_a_file_in_a_listed_folder_is_read
    assert(MarkdownReaders.read?("test/fixtures/sample_project/NOTES.md"))
  end

  def test_another_file_is_not_read
    refute(MarkdownReaders.read?("docs/contributors/no-such-page.md"))
  end

  def test_every_listed_folder_is_a_folder_of_the_repository
    assert_empty(MarkdownReaders::FOLDERS.keys.reject { |folder| File.directory?(File.join(ROOT, folder.to_s)) })
  end

  def test_every_markdown_file_that_a_string_of_the_repositorys_ruby_is_a_path_to_is_listed
    patterns = %w[Rakefile *.gemspec exe/* lib/**/*.rb tasks/**/*.rb tasks/**/*.rake test/**/*.rb packaging/**/*.rb]
    sources = Dir.glob(patterns, base: ROOT).map { |path| [path, File.read(File.join(ROOT, path))] }
    markdown = MarkdownReaders.files(-> (command) { IO.popen(command, chdir: ROOT, &:read) })

    assert_empty(MarkdownReaders.faults(sources, markdown))
  end

  def test_every_check_of_the_gate_says_which_markdown_it_reads
    default = File.read(File.join(ROOT, "Rakefile"))[/^task default: %w\[(.*?)\]/m, 1].to_s.split

    assert_equal(default, MarkdownReaders::CHECKS.keys.map(&:to_s))
  end
end
