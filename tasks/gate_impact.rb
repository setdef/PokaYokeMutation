# frozen_string_literal: true

# Which of the gate's checks a change can reach, from the files that differ
# between a commit whose tree passed the gate and the tree to check.
#
# Each check reads files of the tree, so a check that reads no changed file
# gives the result that it gave for the commit. Only RuboCop, through
# rubocop-md, which reads each file by itself, the REUSE tool, and the link
# check (+docs:links+, which reads every Markdown file) read a Markdown file,
# and only the REUSE tool and the link check, which asks whether the file that
# a link or an image points to is there, read a file under +docs/images/+.
# The suite tests pym alone, and holds no test of a page, so a change made of
# such files alone needs only those checks (+checks+), with RuboCop on the
# changed files that it inspects in the whole gate (+linted+). Any other
# changed file can reach any check, and the whole gate runs: a file with
# another of rubocop-md's extensions, such as +.markdown+, a Markdown file
# under +test/+, where the samples that the tests run pym on live, and every
# other file, signatures included.
#
# The decision rests on the paths alone, and on no list of what reads which
# file, so that nothing has to keep such a list true. A list of the Markdown
# files that the tests read, and a comparison of a signature's two texts to
# find comment lines that alone differ, made the narrow run cover more, at the
# cost of tests of the repository to keep those lists true.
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
# differ from the tree of +green+, a commit whose tree passed the gate.
class GateImpact < Data.define(:changed, :green)
  # The extension of a Markdown file.
  MARKDOWN = ".md"

  # The folder of the suite, whose Markdown files the tests may read.
  TESTS = "test/"

  # The folder of the pages' images, whose files, but Markdown, only the REUSE
  # tool and the link check read.
  IMAGES = "docs/images/"

  # The checks of the gate, by their Rake tasks' names, that read every
  # Markdown file, but RuboCop, which the narrow run gives the changed files
  # by name.
  CHECKS = %w[reuse:lint docs:links].freeze

  # What +to_s+ calls each check that the narrow run runs.
  NAMES = { rubocop: "RuboCop", "reuse:lint": "the REUSE tool", "docs:links": "the link check" }.freeze

  # The word that asks for the narrow run alone.
  NARROW = "narrow"

  # The words that a caller may pass: none, or NARROW.
  WORDS = ["", NARROW].freeze

  # The command that prints the path of each file that RuboCop inspects when
  # no file is named, as the whole gate runs it, one to a line.
  RUBOCOP_TARGETS = %w[bundle exec rubocop --list-target-files].freeze
  private_constant(:MARKDOWN, :TESTS, :IMAGES, :CHECKS, :NAMES, :NARROW, :WORDS, :RUBOCOP_TARGETS)

  # The impact of the change from the commit +green+, whose tree passed the
  # gate, to the folder's files as they are now: tracked files that differ
  # from +green+'s, whether committed or not, and files that git doesn't
  # track and doesn't ignore. Git compares the files with renames off, so a
  # file moved away from a path counts as that path. +run+ takes a git
  # command as an Array of words and gives its output, and raises when the
  # command fails, as it does for a +green+ that isn't a commit.
  def self.since(green, run)
    commit = run.call(["git", "rev-parse", "--verify", "--end-of-options", "#{green}^{commit}"]).strip
    tracked = run.call(["git", "diff", "--name-only", "--no-renames", "-z", commit, "--"])
    untracked = run.call(%w[git ls-files --others --exclude-standard -z])
    new((tracked + untracked).split("\0"), commit)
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
  # runs whole.
  def checks
    CHECKS
  end

  # What the gate runs for the change, and why, for the person who reads its
  # output.
  def to_s
    if whole?
      return "gate:impact: #{reaching} differs from #{green}, and checks besides RuboCop, the REUSE tool, and " \
        "the link check read it, so the whole gate runs."
    end

    "gate:impact: every file that differs from #{green} is #{kinds} (#{changed.join(', ')}), so only " \
      "#{runners} run, and the other checks' results at #{green} hold."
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

  # The kinds of file that the change is made of, for the sentence of +to_s+.
  private def kinds
    found = [
      ("Markdown that only RuboCop, the REUSE tool, and the link check read" unless images_alone?),
      ("an image that only the REUSE tool and the link check read" unless images.empty?),
    ].compact
    found.join(", or ")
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
    path.start_with?(IMAGES) && !markdown?(path)
  end

  # Whether the file at +path+ is Markdown.
  private def markdown?(path)
    File.extname(path) == MARKDOWN
  end

  # The checks that the narrow run runs, as the sentence of +to_s+ names
  # them. RuboCop inspects no image, so a change of images alone doesn't run
  # it.
  private def runners
    names = images_alone? ? checks : ["rubocop", *checks]
    words = names.map { |check| NAMES.fetch(check.to_sym, check) }
    "#{words.take(words.size - 1).join(', ')}#{',' if words.size > 2} and #{words.last}"
  end

  # The first changed file that a check besides those of +checks+ and RuboCop
  # reads, or nil.
  private def reaching
    changed.find do |path|
      next false if image?(path)

      !markdown?(path) || path.start_with?(TESTS)
    end
  end

  # @dynamic changed, green
end
