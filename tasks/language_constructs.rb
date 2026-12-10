# frozen_string_literal: true

# Before any other file of the gem, as in each of the gem's processes. The
# gemspec puts lib on the load path of the bundle.
require "pym/namespace"

require "prism"
require "psych"
require "pym/orchestrator/language_constructs/error_simulator/parsed_file"
require "pym/orchestrator/language_constructs/error_simulator/policy"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require "pym/orchestrator/log"
require "stringio"

# The reference page of the language constructs, written from entries of
# prose and examples, with every example's rows made by the error simulator,
# so that the page and the code can't differ.
#
#   LanguageConstructs.of_pym.to_s # => "<!-- rake docs:language_constructs ..."
class LanguageConstructs
  PATH = "docs/reference/language-constructs.md"
  ENTRIES = File.expand_path("language_constructs.yml", File.dirname(__FILE__))
  NOTE = "<!-- rake docs:language_constructs writes this page from tasks/language_constructs.yml and the error " \
    "simulator. Edit those, not this page: a test fails when the page differs from what the task writes. -->"
  private_constant(:NOTE)

  # The red rabbits of one language construct that pym makes from a piece of
  # code, with every language construct simulated, as it makes them from a
  # file.
  class Construct
    # The language construct's name.
    attr_reader :name

    # Takes the language construct's name.
    def initialize(name)
      @name = name
    end

    # The rows of the construct's red rabbits in +source+.
    def rows(source)
      red_rabbits(source).map do |red_rabbit|
        changed = red_rabbit.edit(source).force_encoding(Encoding::UTF_8)
        Row.between(source, changed) || raise(
          ArgumentError,
          "A red rabbit whose language construct is #{@name} " \
            "changes more than one line of: #{source}"
        )
      end
    end

    # Whether pym makes no red rabbit of the construct in +source+.
    def untouched?(source)
      red_rabbits(source).empty?
    end

    private def red_rabbits(source)
      simulator = PokaYokeMutation.const_get(:Orchestrator)::LanguageConstructs::ErrorSimulator
      parsed = simulator::ParsedFile.of("invoice.rb", Prism.parse(source))
      policy = simulator::Policy.new(log: PokaYokeMutation.const_get(:Orchestrator)::Log.new(StringIO.new))
      simulator::Walk.new(parsed, policy:).red_rabbits.select { |red_rabbit| red_rabbit.construct_name == @name }
    end

    # @dynamic name
  end

  # One row of a table: a line as written, and the line in one red rabbit.
  class Row < Data.define(:original, :red_rabbit)
    # The row of the one line in which +changed+ differs from +source+, or
    # nil when they differ in more than one.
    def self.between(source, changed)
      original, red_rabbit = differing(source.lines(chomp: true), changed.lines(chomp: true))
      new(original.first.to_s.strip, red_rabbit.first.to_s.strip) if original.one? && red_rabbit.one?
    end

    # The row in a Markdown table.
    def to_s
      cells = [original, red_rabbit].map do |text|
        escaped = text.gsub("|", "\\|")
        escaped.include?("`") ? "`` #{escaped} ``" : "`#{escaped}`"
      end
      "| #{cells.join(' | ')} |"
    end

    # The lines of +before+ and of +after+ between those that the two share
    # at their start and at their end.
    def self.differing(before, after)
      start = alike(before, after)
      finish = alike(before.reverse, after.reverse)
      [between_ends(before, start, finish), between_ends(after, start, finish)]
    end
    private_class_method(:differing)

    # The lines of +lines+ after the first +start+ and before the last +finish+.
    def self.between_ends(lines, start, finish)
      lines.drop(start).take([lines.size - start - finish, 0].max)
    end
    private_class_method(:between_ends)

    # How many lines +before+ and +after+ share at their start.
    def self.alike(before, after)
      before.zip(after).take_while { |pair| pair.first == pair.last }
        .size
    end
    private_class_method(:alike)

    # @dynamic original, red_rabbit
  end

  # One thing that pym leaves alone: a line of the entry's list, and the
  # code that shows it.
  class LeftAlone < Data.define(:text, :checks)
    # The thing in ENTRIES' form.
    def self.of(item)
      new(item["text"], item["checks"])
    end

    # The line in the entry's list, once each of its checks shows that pym
    # makes no red rabbit of +construct+ from it.
    def line(construct)
      touched = checks.reject { |source| construct.untouched?(source) }
      unless touched.empty?
        raise(
          ArgumentError,
          "pym makes a red rabbit whose language construct is #{construct.name}, which the entry " \
            "says it leaves alone, from: #{touched.join(', ')}"
        )
      end

      "- #{text}"
    end

    # @dynamic text, checks
  end

  # One language construct's entry: its name, a paragraph on what it covers,
  # the examples whose red rabbits make its table, and what pym leaves alone.
  class Entry < Data.define(:name, :covers, :examples, :left_alone)
    # The snippet comments that give each table's examples the license of the
    # examples in the documentation, which the REUSE tool would otherwise read
    # as this file's.
    # REUSE-IgnoreStart
    SNIPPET_BEGIN = [
      "<!-- SPDX-SnippetBegin -->",
      "<!-- SPDX-License-Identifier: MIT-0 -->",
      "<!-- SPDX-SnippetCopyrightText: 2026 setdef -->",
      "",
    ].freeze
    SNIPPET_END = ["", "<!-- SPDX-SnippetEnd -->"].freeze
    # REUSE-IgnoreEnd
    private_constant(:SNIPPET_BEGIN, :SNIPPET_END)

    # The entry in ENTRIES' form.
    def self.of(entry)
      new(entry["name"], entry["covers"], entry["examples"], entry["left_alone"].map { |item| LeftAlone.of(item) })
    end

    # The entry's lines on the page.
    def lines
      construct = Construct.new(name)
      ["## `#{name}`", "", covers, "", *SNIPPET_BEGIN, *table(construct), *SNIPPET_END, *left_alone_list(construct)]
    end

    private def table(construct)
      rows = examples.flat_map { |example| rows_of(construct, example) }
      ["| Original | Red rabbit |", "| - | - |", *rows.map(&:to_s)]
    end

    private def rows_of(construct, example)
      rows = construct.rows(example)
      raise(ArgumentError, "pym doesn't make a red rabbit whose language construct is #{name} from: #{example}") if
        rows.empty?

      rows
    end

    private def left_alone_list(construct)
      return [] if left_alone.empty?

      ["", "What `pym` leaves alone:", "", *left_alone.map { |item| item.line(construct) }]
    end

    # @dynamic name, covers, examples, left_alone
  end
  public_constant(:PATH, :ENTRIES, :Construct, :Row, :LeftAlone, :Entry)

  # The entries in ENTRIES, in its order.
  def self.entries
    Psych.safe_load_file(ENTRIES)["entries"].map { |entry| Entry.of(entry) }
  end

  # The page of the language constructs that the error simulator has, in its
  # order, with the introduction and the entries in ENTRIES.
  def self.of_pym
    simulator = PokaYokeMutation.const_get(:Orchestrator)::LanguageConstructs::ErrorSimulator
    new(simulator::ALL.map(&:name), entries, Psych.safe_load_file(ENTRIES)["intro"])
  end

  # Takes the names of the language constructs, in the order of the page, an
  # entry for each, and the introduction, in Markdown, in which +%<count>d+
  # stands for the number of names.
  def initialize(names, entries, intro = "")
    @names = names
    @entries = entries.to_h { |entry| [entry.name, entry] }
    @intro = intro
  end

  # The page's text.
  def to_s
    sections = ordered.flat_map { |entry| ["", *entry.lines] }
    "#{[NOTE, '', format(@intro, count: @names.size), *sections].join("\n")}\n"
  end

  private def ordered
    named = @entries.keys
    check_names(@names - named, named - @names)
    @names.filter_map { |name| @entries[name] }
  end

  private def check_names(missing, extra)
    return if missing.empty? && extra.empty?

    raise(
      ArgumentError,
      "Entries and language constructs differ: without an entry #{missing}, without a " \
        "language construct #{extra}"
    )
  end
end
