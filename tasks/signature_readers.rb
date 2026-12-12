# frozen_string_literal: true

require "rbs"
require_relative "ruby_strings"

# Which of the gate's checks read the comment lines of a signature, a +.rbs+
# file. A comment line holds a comment and nothing else; a comment after a
# declaration, on the declaration's line, isn't one. GateImpact runs only the
# checks that read comment lines for a change after which every signature's
# declarations are as they were (+comments_alone?+).
#
# Steep, rbs validate, and docs:private_constants read signatures through
# RBS's parser, which skips whitespace and comments, and steep:no_untyped
# reads every line of a signature but its comment lines. So two texts of a
# signature whose tokens are the same, once RBS's lexer has left out
# whitespace and comment lines, give those checks the same input. A line
# that starts with a +#+ inside an annotation or a string isn't a comment
# line: it is part of that token.
#
# CHECKS says, for each check of the gate, what of a signature it reads, and
# a test compares it with the Rakefile. FILES lists each Ruby file of the
# repository whose strings name a signature, or a folder that holds one, with
# what it reads of them, and a test finds those files with +faults+, so that
# whoever writes a new reader of signatures says here what it reads. Like
# MarkdownReaders, +faults+ doesn't see a reader that names neither, such as
# +Dir.glob("**/*")+, or that names a folder by a word with no +/+, such as
# +"sig"+: list such a file in FILES when you write it.
#
# === Examples
#
#   SignatureReaders.comments_alone?("# One.\nmodule A\nend\n", "# Two.\nmodule A\nend\n") # => true
#   SignatureReaders.comment_checks # => ["rubocop", "reuse:lint", "rdoc:coverage"]
class SignatureReaders
  # The extension of a signature.
  EXTENSION = ".rbs"
  public_constant(:EXTENSION)

  # Each check that `rake` runs, in its order, with what of a signature it
  # reads: its comment lines among the rest (+:comments+), everything but its
  # comment lines (+:declarations+), or no signature (+:none+).
  CHECKS = {
    "bundle:frozen": :none,
    "test:ruby": :none,
    rubocop: :comments,
    rubycritic: :none,
    steep: :declarations,
    architecture: :none,
    "reuse:lint": :comments,
    "rdoc:coverage": :comments,
    "docs:placement": :none,
    "docs:links": :none,
    "docs:private_constants": :declarations,
  }.freeze
  public_constant(:CHECKS)

  # Each Ruby file whose strings name a signature or a folder of them, with
  # what reads the signatures.
  FILES = {
    Rakefile: "RDoc reads the comment lines of the signatures under sig/ but sig/_internal/, and rdoc:coverage " \
      "counts what they leave undocumented",
    Steepfile: "Steep reads the declarations under sig/, steep/, and tasks/sig/",
    "pym.gemspec": "RubyGems packs the signatures under sig/ into the gem",
    "tasks/docs.rake": "docs:private_constants reads the declarations under sig/, and rbs validate those outside " \
      "sig/_internal/",
    "tasks/private_constant_docs.rb": "docs:private_constants reads which side of sig/_internal/ each " \
      "declaration is on",
    "tasks/shared/lint.rake": "RubyCritic gets sig/ but analyzes only Ruby files, and Inch's doc:suggest, " \
      "which the gate doesn't run, reads the signatures under sig/",
    "tasks/signature_readers.rb": "this list names sig/, and gate:impact gives comments_alone? the two texts of " \
      "a changed signature, whose tokens it compares but for comment lines and whitespace",
    "tasks/shared/steep.rake": "steep:no_untyped reads every line of the signatures under sig/ but comment lines",
    "test/private_constant_docs_test.rb": "its messages name sig/_internal/, and it reads no signature of the " \
      "repository",
    "test/private_constant_docs_hook_test.rb": "its messages name sig/_internal/, and it reads no signature of " \
      "the repository",
  }.freeze
  public_constant(:FILES)

  # The tokens of RBS's lexer that a check of declarations never reads:
  # whitespace, and a comment that is the first token on its line.
  SKIPPED = %i[tTRIVIA tLINECOMMENT].freeze

  # A character that a glob reads.
  GLOB = /[*?\[{]/

  # Dir.glob's flags, under which a +*+ matches no +/+ and a +**/+ matches
  # any number of folders.
  MATCH = File::FNM_PATHNAME | File::FNM_EXTGLOB
  private_constant(:SKIPPED, :GLOB, :MATCH)

  # Whether +before+ and +after+, two texts of a signature, differ in comment
  # lines and whitespace alone, so that the checks that read only
  # declarations give the same result for both.
  def self.comments_alone?(before, after)
    declared(before) == declared(after)
  end

  # The checks of CHECKS that read comment lines, by name.
  def self.comment_checks
    CHECKS.filter_map { |check, reads| check.to_s if reads == :comments }
  end

  # The paths, from the repository's root, of the signatures in the folder:
  # those that git tracks and those that it doesn't track and doesn't ignore.
  # +run+ takes a git command as an Array of words and gives its output.
  def self.files(run)
    run.call(%w[git ls-files -z --cached --others --exclude-standard]).split("\0").select do |path|
      File.extname(path) == EXTENSION
    end
  end

  # The paths of the files that FILES lists, from the repository's root.
  def self.listed
    FILES.keys.map(&:to_s)
  end

  # One line for each Ruby file of +sources+ whose strings name a signature of
  # +signatures+, or a folder that holds one, and that FILES doesn't list, and
  # one for each file of +sources+ that FILES lists and whose strings name
  # none. +sources+ are pairs of a Ruby file's path and its source, and
  # +signatures+ holds the paths of the repository's signatures, from its
  # root.
  def self.faults(sources, signatures)
    held = holders(signatures)
    named = sources.filter_map { |path, source| path if names?(source, signatures, held) }
    given = sources.map(&:first)
    unlisted = (named - listed).map do |path|
      "A string in #{path} names a signature or a folder of them, and SignatureReaders::FILES doesn't list #{path}."
    end
    unlisted + ((listed & given) - named).map do |path|
      "SignatureReaders::FILES lists #{path}, whose strings name no signature or folder of them."
    end
  end

  # The tokens of +source+ that a check of declarations reads, each as its
  # type and its text.
  private_class_method def self.declared(source)
    RBS::Parser.lex(source).value.filter_map do |token|
      [token.type, token.value] unless SKIPPED.include?(token.type)
    end
  end

  # Whether a word of a string in +source+ is the path of a signature, or of a
  # folder that holds one, with a +/+ in it, or is a pattern with +.rbs+ in it
  # that matches a signature. A word without a +/+, such as +sig+, is as often
  # a method's name, as in Sorbet's +sig+, as a folder's.
  private_class_method def self.names?(source, signatures, held)
    words(source).any? do |word|
      word.match?(GLOB) ? pattern_names?(word, signatures) : path_names?(word, held)
    end
  end

  # The paths of +signatures+ and of the folders that hold them, found once
  # for every file that +faults+ reads, in a Set that answers in constant time.
  private_class_method def self.holders(signatures)
    Set.new(signatures + signatures.flat_map { |path| ancestors(path) })
  end

  # The words of the strings in +source+. A NUL separates words too, as in
  # git's lists, and File.fnmatch? refuses one.
  private_class_method def self.words(source)
    RubyStrings.in_source(source).flat_map { |text| text.scrub.split(/[\s\0]+/) }
  end

  # Whether +word+, a pattern, has +.rbs+ in it and matches one of
  # +signatures+.
  private_class_method def self.pattern_names?(word, signatures)
    word.include?(EXTENSION) && signatures.any? { |path| File.fnmatch?(word, path, MATCH) }
  end

  # Whether +word+ has a +/+ in it and, but for a +/+ at its end, is in
  # +held+, the Set of the paths that +holders+ gives.
  private_class_method def self.path_names?(word, held)
    word.include?("/") && held.include?(word.chomp("/"))
  end

  # The folders that hold +path+, from the outermost: "a" and "a/b" for
  # "a/b/c.rbs".
  private_class_method def self.ancestors(path)
    parts = File.dirname(path).split("/") - ["."]
    parts.each_index.map { |index| parts.take(index + 1).join("/") }
  end
end
