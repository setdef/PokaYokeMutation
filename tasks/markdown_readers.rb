# frozen_string_literal: true

require "pathname"
require_relative "ruby_strings"

# Which Markdown files the gate's checks read. GateImpact runs only RuboCop,
# the REUSE tool, and the link check for a change made of Markdown files that
# no other check reads.
#
# RuboCop, through rubocop-md, reads the Ruby in every Markdown file, the
# REUSE tool reads every file, and the link check reads every Markdown file.
# Any other check reads only the Markdown files that FILES lists and those in
# the folders that FOLDERS lists.
#
# Ruby code that reads a Markdown file has a string that is a path to it, or a
# pattern that matches it, from the repository's root, from the Ruby file's
# folder, or from docs/, where DocSnippets.of looks. +faults+ resolves each
# string with +.md+ at the end of a name from all three, and by its end when
# none of the three folders contains the file. It matches each word of a
# string that has a glob character and the word +md+, such as +docs/*.md+ or
# +**/*.{rb,md}+, against the Markdown files, and it reads an interpolation as
# a +*+. It reports each file that neither FILES nor FOLDERS covers. It skips a
# web address, since no check reads a page on the web, and a path that no
# Markdown file of the repository ends with.
#
# A check that finds files by a folder's name alone, such as
# +Dir.glob("docs/**/*")+, has no +md+ in its strings, so +faults+ doesn't see
# it: put the folder in FOLDERS when you write such a check.
#
# === Examples
#
#   MarkdownReaders.faults([["test/a_test.rb", 'File.read("docs/a.md")']], ["docs/a.md"])
#   # => ["A string in test/a_test.rb is a path to docs/a.md, which neither MarkdownReaders::FILES nor FOLDERS lists."]
class MarkdownReaders
  # Each Markdown file that a check reads besides RuboCop, the REUSE tool, and
  # the link check, with what reads it.
  FILES = {
    "CHANGELOG.md": "RubyGems packs it into the gem, from the gemspec's list, and CI's release job reads it",
    "README.md": "RubyGems packs it into the gem, from the gemspec's list, and test/user_page_versions_test.rb " \
      "reads it for the lines that state pym's version",
    "docs/README.md": "test/user_page_versions_test.rb reads it for the lines that state pym's version, and the " \
      "strings \"README.md\" in pym.gemspec and in two tests resolve to it from docs/, where DocSnippets.of looks",
    "docs/reference/glossary.md": "rake docs:usage_pages reads its headings to link each term on the pages that " \
      "it writes, which test/usage_pages_test.rb compares",
    "docs/reference/language-constructs.md": "test/language_constructs_test.rb compares it with what " \
      "rake docs:language_constructs writes",
    "docs/reference/pym-command.md": "test/usage_pages_test.rb compares it with what rake docs:usage_pages writes",
    "docs/reference/pym-config-kdl.md": "test/usage_pages_test.rb compares it with what rake docs:usage_pages " \
      "writes, and test/pym/orchestrator/configure/config_options_test.rb checks the options it lists",
    "docs/tutorials/find-what-your-poka-yokes-miss.md": "test/tutorials/find_what_your_poka_yokes_miss_test.rb " \
      "follows its steps and compares its output with what its commands print",
    "docs/tutorials/answer-every-kind-of-miss.md": "test/tutorials/answer_every_kind_of_miss_test.rb follows " \
      "its steps and compares its output with what pym prints",
    "docs/tutorials/verify-a-rails-app.md": "test/tutorials/verify_a_rails_app_test.rb follows its steps and " \
      "compares its output with what its commands print",
    "docs/tutorials/keep-the-miss-rate-down.md": "test/tutorials/keep_the_miss_rate_down_test.rb takes its " \
      "steps through test/support/tutorial_page.rb and compares each output it shows with what its command prints",
    "docs/tutorials/see-red-rabbits-while-you-write.md": "test/tutorials/see_red_rabbits_while_you_write_test.rb " \
      "starts pym with the words of its settings and compares what it says the editor shows with what pym sends",
    "docs/how-to/verify-a-rails-app.md": "test/doc_snippets_test.rb reads it, and the tests of a Rails project " \
      "run its snippets through test/support/doc_snippets.rb",
  }.freeze
  public_constant(:FILES)

  # Each folder whose files a check reads whole, Markdown included, with what
  # reads it. No string has the path of a file there.
  FOLDERS = {
    "docs/examples/shop/first/": "test/tutorials/find_what_your_poka_yokes_miss_test.rb copies it into the folder " \
      "where it takes the steps of docs/tutorials/find-what-your-poka-yokes-miss.md",
    "docs/examples/shop/coupons/": "test/tutorials/answer_every_kind_of_miss_test.rb copies it into a project " \
      "that it runs",
    "docs/examples/shop/changes/": "test/support/tutorial_page.rb copies it into the folder where it takes the " \
      "steps of docs/tutorials/keep-the-miss-rate-down.md",
    "docs/examples/shop/rails/": "test/tutorials/verify_a_rails_app_test.rb copies it into the folder where it " \
      "takes the steps of docs/tutorials/verify-a-rails-app.md",
    "docs/examples/shop/editor/": "test/tutorials/see_red_rabbits_while_you_write_test.rb copies it into the " \
      "folder where it takes the steps of docs/tutorials/see-red-rabbits-while-you-write.md",
    "docs/explanation/": "test/user_page_versions_test.rb reads each page, for the lines that state pym's version",
    "docs/how-to/": "test/user_page_versions_test.rb reads each page, for the lines that state pym's version",
    "docs/reference/": "test/user_page_versions_test.rb reads each page, for the lines that state pym's version",
    "docs/tutorials/": "test/user_page_versions_test.rb reads each page, for the lines that state pym's version",
    "test/fixtures/": "the tests copy a sample project's folder into a project they run, and some list its files",
  }.freeze
  public_constant(:FOLDERS)

  # Each check that `rake` runs, in its order, with the Markdown it reads:
  # +:every+ file, the files that FILES lists (+:listed+), or +:none+. A test
  # compares it with the Rakefile, so whoever adds a check to the gate says
  # here which Markdown it reads.
  CHECKS = {
    "bundle:frozen": :none,
    "test:ruby": :listed,
    rubocop: :every,
    rubycritic: :none,
    steep: :none,
    architecture: :none,
    "reuse:lint": :every,
    "rdoc:coverage": :none,
    "docs:placement": :none,
    "docs:links": :every,
    "docs:private_constants": :none,
  }.freeze
  public_constant(:CHECKS)

  # The Markdown files that the strings of one Ruby file reach: the paths that
  # they are, and the patterns.
  class Source
    # A path that ends in .md, a web address, a character that a glob reads,
    # and the word that a pattern for Markdown files has.
    PATH = %r{[\w./-]*\w\.md\b}
    ADDRESS = %r{\w+://\S*}
    GLOB = /[*?\[{]/
    EXTENSION = /\bmd\b/
    # Dir.glob's flags, which let a +*+ match a +/+ too, because an
    # interpolation can stand for a folder as well as a name.
    MATCH = File::FNM_EXTGLOB | File::FNM_DOTMATCH
    private_constant(:PATH, :ADDRESS, :GLOB, :EXTENSION, :MATCH)

    # Takes the strings of +source+, the text of the Ruby file at +path+, to
    # match against +markdown+, the paths of the repository's Markdown files.
    def initialize(path, source, markdown)
      @path = path
      @markdown = markdown
      @texts = RubyStrings.in_source(source).map { |text| text.scrub.gsub(ADDRESS, "") }
    end

    # One line for each Markdown file that a string is a path to, and for each
    # pattern that matches one, where neither FILES nor FOLDERS covers it.
    def faults
      path_faults + pattern_faults
    end

    # The faults of the Markdown files that the strings are paths to.
    private def path_faults
      names = @texts.flat_map { |text| paths_in(text) }
      files = names.flat_map { |name| resolved(name) }
      files.uniq.filter_map do |file|
        next if MarkdownReaders.read?(file)

        "A string in #{@path} is a path to #{file}, which neither MarkdownReaders::FILES nor FOLDERS lists."
      end
    end

    # The faults of the patterns among the strings.
    private def pattern_faults
      globs = @texts.flat_map { |text| patterns_in(text) }
      globs.uniq.filter_map { |glob| matching(glob) }
    end

    # Each word of +text+ that a glob reads as a pattern and that has the word
    # +md+.
    private def patterns_in(text)
      text.split.select { |word| word.match?(GLOB) && word.match?(EXTENSION) }
    end

    # The fault of +glob+, or nil when it matches no Markdown file that neither
    # FILES nor FOLDERS covers.
    private def matching(glob)
      files = matched(glob).reject { |file| MarkdownReaders.read?(file) }
      return if files.empty?

      "A string in #{@path} is a pattern, #{glob}, that matches Markdown files that neither " \
        "MarkdownReaders::FILES nor FOLDERS lists, such as #{files.first}."
    end

    # The Markdown files that +glob+ matches from the root, from the Ruby
    # file's folder, or from docs. The glob also matches without its +**/+,
    # which Dir.glob reads as any number of folders, none included.
    private def matched(glob)
      globs = [glob, glob.gsub("**/", "")]
      texts = bases.flat_map { |base| globs.map { |text| Pathname.new("#{base}#{text}").cleanpath.to_s } }
      @markdown.select { |file| texts.any? { |text| File.fnmatch?(text, file, MATCH) } }
    end

    # The folders that a path in the Ruby file may start from: the root, the
    # file's folder, and docs.
    private def bases
      ["", ("#{File.dirname(@path)}/" unless File.dirname(@path) == "."), "docs/"].compact
    end

    # Each path in +text+ that ends in .md. String#scan gives each match whole
    # here, since PATH has no groups, but its signature also allows the groups,
    # so the matches come from their MatchData.
    private def paths_in(text)
      text.enum_for(:scan, PATH).map { Regexp.last_match.to_s }
    end

    # The Markdown files that +name+ may be a path to: from the root, from the
    # Ruby file's folder, or from docs, or, when none of those is a file, each
    # file whose path ends with the most of +name+'s last parts that any path
    # ends with. A path built from parts, such as "#{root}/docs/a.md", shows
    # only its end.
    private def resolved(name)
      found = bases.map { |base| Pathname.new("#{base}#{name}").cleanpath.to_s } & @markdown
      found.empty? ? ending(name) : found
    end

    # The Markdown files whose paths end with the most of +name+'s last parts.
    private def ending(name)
      parts = name.split("/") - ["", ".", ".."]
      tails = parts.size.downto(1).map { |count| parts.last(count).join("/") }
      found = tails.lazy.map { |tail| @markdown.select { |file| "/#{file}".end_with?("/#{tail}") } }
      found.find(&:any?) || []
    end
  end
  private_constant(:Source)

  # The paths, from the repository's root, of the Markdown files in the
  # folder: those that git tracks and those that it doesn't track and doesn't
  # ignore, since a check reads a file that isn't committed yet too. +run+
  # takes a git command as an Array of words and gives its output.
  def self.files(run)
    run.call(%w[git ls-files -z --cached --others --exclude-standard]).split("\0").select do |path|
      File.extname(path) == ".md"
    end
  end

  # The paths of the files that FILES lists, from the repository's root.
  def self.listed
    FILES.keys.map(&:to_s)
  end

  # Whether a check besides RuboCop, the REUSE tool, and the link check reads
  # the Markdown file at +path+, from the repository's root: FILES lists it, or
  # it is in a folder of FOLDERS.
  def self.read?(path)
    listed.include?(path) || FOLDERS.keys.any? { |folder| path.start_with?(folder.to_s) }
  end

  # One line for each Markdown file that a string in +sources+ is a path to
  # and neither FILES nor FOLDERS covers, one for each pattern that matches
  # such a file, and one for each file of FILES that +markdown+ lacks.
  # +sources+ are pairs of a Ruby file's path and its source, and +markdown+
  # holds the paths of the repository's Markdown files, from its root.
  def self.faults(sources, markdown)
    gone = (listed - markdown).map do |file|
      "MarkdownReaders::FILES lists #{file}, which the repository doesn't hold."
    end
    sources.flat_map { |path, source| Source.new(path, source, markdown).faults } + gone
  end
end
