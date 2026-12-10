# frozen_string_literal: true

require_relative "markdown_readers"
require_relative "signature_readers"

# Which of the gate's checks a change can reach, from the files that differ
# between a commit whose tree passed the gate and the tree to check.
#
# Each check reads files of the tree, so a check that reads no changed file
# gives the result that it gave for the commit. Only RuboCop, through
# rubocop-md, which reads each file by itself, the REUSE tool, and the link
# check (+docs:links+, which reads every Markdown file) read a Markdown file
# that MarkdownReaders.read? rejects. Only the REUSE tool, which reads every
# file, and the link check, which asks whether the file that a link or an image
# points to is there, read a file under +docs/images/+ that isn't Markdown
# (an image): no other check names that folder, or lists its files. Only the checks that
# SignatureReaders.comment_checks names, RuboCop, the REUSE tool, and
# rdoc:coverage, read a signature's comment lines, so they alone can tell a
# signature whose comment lines alone differ (+commented+) from the one at
# the commit. A change made of such files and images alone needs only those
# checks (+checks+), with RuboCop on the changed files that it inspects in the
# whole gate (+linted+). Any other changed file can reach any check, and the
# whole gate runs: a Markdown file that MarkdownReaders.read? accepts, a
# file with another of rubocop-md's extensions, such as +.markdown+, a
# signature whose declarations differ, a new or deleted signature, and every
# other file.
#
# MarkdownReaders.read? and SignatureReaders::CHECKS are lists that people
# keep, and +test/markdown_readers_test.rb+ and
# +test/signature_readers_test.rb+ check them against the repository. A
# change to any Markdown file, a new one included, therefore runs the first
# test file too, and a signature whose comment lines alone differ the second
# (+tests+): without them, a new page that a string in the Ruby is a path to
# would pass as a file that no check reads, and a new check that reads
# comment lines would never run for them.
#
# A caller that can't afford the whole gate asks for the narrow run alone, with
# +narrow?+ and +refusal+: the task then refuses a change that needs the whole
# gate, before it runs any check, instead of starting that gate.
#
# === Examples
#
#   impact = GateImpact.since("origin/trunk", -> (command) { IO.popen(command, &:read) })
#   impact.whole? # => false when only docs/how-to/install-pym.md differs
#   impact.linted(-> (command) { IO.popen(command, &:read) }) # => ["docs/how-to/install-pym.md"]
#
# +changed+ holds the paths, from the repository's root, of the files that
# differ from the tree of +green+, a commit whose tree passed the gate, and
# +commented+ those of the signatures among them whose comment lines alone
# differ.
class GateImpact < Data.define(:changed, :green, :commented)
  # The extension of a Markdown file.
  MARKDOWN = ".md"

  # The test file that checks MarkdownReaders against the repository.
  READERS_TEST = "test/markdown_readers_test.rb"

  # The test file that checks SignatureReaders against the repository.
  SIGNATURES_TEST = "test/signature_readers_test.rb"

  # The folder of the pages' images, whose files, but Markdown, only the REUSE
  # tool and the link check read.
  IMAGES = "docs/images/"

  # The check that the narrow run gives the changed files by name, and so
  # never runs as a whole.
  RUBOCOP = "rubocop"

  # What +to_s+ calls each check that the narrow run runs.
  NAMES = { rubocop: "RuboCop", "reuse:lint": "the REUSE tool", "docs:links": "the link check" }.freeze

  # The word that asks for the narrow run alone.
  NARROW = "narrow"

  # The words that a caller may pass: none, or NARROW.
  WORDS = ["", NARROW].freeze

  # The command that prints the path of each file that RuboCop inspects when
  # no file is named, as the whole gate runs it, one to a line.
  RUBOCOP_TARGETS = %w[bundle exec rubocop --list-target-files].freeze
  private_constant(
    :MARKDOWN, :READERS_TEST, :SIGNATURES_TEST, :RUBOCOP, :IMAGES, :NAMES, :NARROW, :WORDS, :RUBOCOP_TARGETS
  )

  # The impact of the change from the commit +green+, whose tree passed the
  # gate, to the folder's files as they are now: tracked files that differ
  # from +green+'s, whether committed or not, and files that git doesn't
  # track and doesn't ignore. Git compares the files with renames off, so a
  # file moved away from a listed path counts as that path. +run+ takes a
  # git command as an Array of words and gives its output, and raises when
  # the command fails, as it does for a +green+ that isn't a commit. +read+
  # takes a path and gives the text of the file there now.
  def self.since(green, run, read = -> (path) { File.read(path) })
    commit = run.call(["git", "rev-parse", "--verify", "--end-of-options", "#{green}^{commit}"]).strip
    tracked = run.call(["git", "diff", "--name-only", "--no-renames", "-z", commit, "--"])
    untracked = run.call(%w[git ls-files --others --exclude-standard -z])
    new((tracked + untracked).split("\0"), commit, commented_since(commit, run, read))
  end

  # Takes the changed files, the commit, and the signatures among the files
  # whose comment lines alone differ, none unless given.
  def initialize(changed:, green:, commented: [])
    super
  end

  # Whether a changed file can reach a check besides those of +checks+ and
  # RuboCop.
  def whole?
    !reaching.nil?
  end

  # The changed files that RuboCop inspects in the whole gate, for the narrow
  # run to name to it. Named, RuboCop inspects a file that it skips when it
  # finds the files itself, as it skips a folder whose name starts with a
  # dot, such as +.issues+, so the narrow run names only the changed files
  # that RuboCop lists when +run+ runs RuboCop with no file named. +run+
  # takes a command as an Array of words and gives its output. A deleted file
  # isn't on that list.
  def linted(run)
    targets = run.call(RUBOCOP_TARGETS).lines(chomp: true)
    changed & targets
  end

  # The checks of the gate, by their Rake tasks' names, that the narrow run
  # runs whole: those that read every Markdown file, and, when a signature's
  # comment lines alone differ, those that read comment lines, but RuboCop,
  # which gets +linted+ instead.
  def checks
    markdown = MarkdownReaders::CHECKS.filter_map { |check, reads| check.to_s if reads == :every }
    comments = SignatureReaders.comment_checks.reject { commented.empty? }
    (markdown | comments) - [RUBOCOP]
  end

  # The test files to run besides +checks+ and RuboCop when the whole gate
  # doesn't run: the one that checks MarkdownReaders, when any changed file
  # is a Markdown file, added, deleted, moved, or edited, and the one that
  # checks SignatureReaders, when a signature's comment lines alone differ,
  # since the decision that those checks alone read them rests on those
  # lists. Any other change reaches no test file here.
  def tests
    markdown = changed.any? { |path| File.extname(path) == MARKDOWN }
    [(READERS_TEST if markdown), (SIGNATURES_TEST unless commented.empty?)].compact
  end

  # What the gate runs for the change, and why, for the person who reads its
  # output.
  def to_s
    if whole?
      return "gate:impact: #{reaching} differs from #{green}, and checks besides RuboCop, the REUSE tool, and " \
        "the link check read it, so the whole gate runs."
    end

    "gate:impact: every file that differs from #{green} is #{kinds} (#{changed.join(', ')}), so only " \
      "#{runners} run#{tests_note}, and the other checks' results at #{green} hold."
  end

  # Why a caller that passed +word+ doesn't get what it asked for, or nil.
  # The word "narrow" asks for the narrow run alone, so a change that needs
  # the whole gate is refused, with the words that say what to run instead,
  # for the caller to pick where. No word asks for whatever the change needs.
  # Any other word raises an ArgumentError, since a misspelling that asked
  # for nothing would start the whole gate.
  def refusal(word)
    raise(ArgumentError, %(gate:impact takes one option, "#{NARROW}", not "#{word}".)) unless WORDS.include?(word)
    return unless word == NARROW && whole?

    "gate:impact: refused. #{reaching} differs from #{green}, and checks besides RuboCop, the REUSE tool, and the " \
      "link check read it, so this change needs the whole gate, not the narrow run. Nothing ran. Run " \
      "`bundle exec rake` for the whole gate, or leave out `#{NARROW}` and gate:impact runs it."
  end

  # The signatures that differ from the ones at +commit+ in comment lines
  # alone: of those that git has at +commit+ and still has, edited, the ones
  # whose two texts SignatureReaders.comments_alone? accepts.
  private_class_method def self.commented_since(commit, run, read)
    pattern = "*#{SignatureReaders::EXTENSION}"
    edited = run.call(["git", "diff", "--name-only", "--no-renames", "--diff-filter=M", "-z", commit, "--", pattern])
    edited.split("\0").select do |path|
      SignatureReaders.comments_alone?(run.call(["git", "show", "#{commit}:#{path}"]), read.call(path))
    end
  end

  # The kinds of file that the change is made of, for the sentence of +to_s+.
  private def kinds
    found = [
      ("Markdown that only RuboCop, the REUSE tool, and the link check read" if markdown?),
      ("a signature whose comment lines alone differ" unless commented.empty?),
      ("an image that only the REUSE tool and the link check read" unless images.empty?),
    ].compact
    sentence(found, "or")
  end

  # Whether a changed file is Markdown, or none is changed, which the
  # sentence of +to_s+ words as Markdown.
  private def markdown?
    changed.empty? || changed.size > commented.size + images.size
  end

  # Whether every changed file is an image.
  private def images_alone?
    !changed.empty? && images.size == changed.size
  end

  # The changed files that are images.
  private def images
    changed.select { |path| image?(path) }
  end

  # Whether the file at +path+ is an image: in the folder of IMAGES and not
  # Markdown, which the Markdown rules decide.
  private def image?(path)
    path.start_with?(IMAGES) && File.extname(path) != MARKDOWN
  end

  # The checks that the narrow run runs, as the sentence of +to_s+ names
  # them. RuboCop inspects no image, so a change of images alone doesn't run
  # it.
  private def runners
    names = images_alone? ? checks : [RUBOCOP, *checks]
    sentence(names.map { |check| NAMES.fetch(check.to_sym, check) }, "and")
  end

  # +items+ in a sentence, joined by +word+, with a comma before it unless
  # two items are joined by "and".
  private def sentence(items, word)
    return items.first if items.one?
    return items.join(" and ") if items.size == 2 && word == "and"

    "#{items.take(items.size - 1).join(', ')}, #{word} #{items.last}"
  end

  # The words that add the test files of +tests+ to the sentence of +to_s+, or
  # nothing when there are none.
  private def tests_note
    return "" if tests.empty?
    return ", with #{tests.first}, which keeps the list of what reads those files true" if tests.one?

    ", with #{tests.join(' and ')}, which keep the lists of what reads those files true"
  end

  # The first changed file that a check besides those of +checks+ and RuboCop
  # reads, or nil.
  private def reaching
    changed.find do |path|
      next false if commented.include?(path) || image?(path)

      File.extname(path) != MARKDOWN || MarkdownReaders.read?(path)
    end
  end

  # @dynamic changed, green, commented
end
