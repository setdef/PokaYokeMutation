# frozen_string_literal: true

require_relative("../test_helper")
require "json"
require "open3"
require "pym/orchestrator/cli/usage/flags"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"

# pym.usage.kdl, the Usage spec of the command line, as the usage command that
# mise.toml pins reads it. Its usage-lib can be newer than the one that
# ferro-usage_lib binds, which reads the spec for pym.
class UsageSpec
  PATH = File.expand_path("../../pym.usage.kdl", __dir__)
  public_constant(:PATH)

  # A failure of the usage command to read the spec.
  class Unreadable < StandardError
  end

  # A command of the spec, with its flags, its arguments, and its channels.
  class Command
    def initialize(fields)
      @fields = fields
    end

    def flags
      @fields[:flags].map { |flag| Flag.new(flag) }
    end

    def flag(name)
      flags.find { |flag| flag.name == name }
    end

    def subcommands
      @fields[:subcommands].transform_values { |fields| Command.new(fields) }
    end

    def arguments
      @fields[:args].map { |arg| [arg[:name], arg[:double_dash], arg.dig(:choices, :choices)] }
    end

    def defaults
      given = flags.select(&:value?).to_h { |flag| [flag.name, flag.default] }
      given.compact
    end
  end

  # A flag as the spec declares it, written as TakenFlag writes a flag that pym
  # takes.
  class Flag
    def initialize(fields)
      @fields = fields
    end

    def name
      @fields[:name]
    end

    def signature
      names = @fields[:short].map { |short| "-#{short}" } + @fields[:long].map { |long| "--#{long}" }
      words = [names.join(" ")]
      words << "<value>" if value?
      words << "repeated" if @fields[:var]
      [*words, @fields[:negate]].compact.join(" ")
    end

    def value?
      @fields.key?(:arg)
    end

    def default
      @fields[:default]&.join
    end

    def choices
      @fields.dig(:arg, :choices, :choices)
    end

    def names
      @fields[:short].map { |short| "-#{short}" } + @fields[:long].map { |long| "--#{long}" }
    end
  end

  # An option of the spec's config block, with its types named as
  # PokaYokeMutation::Orchestrator::Configure::ValueTypes names them.
  class Option
    TYPES = { string: "string", url: "web address", uint: "whole number", float: "number", bool: "boolean" }.freeze
    private_constant(:TYPES)

    attr_reader :name

    def initialize(name, fields)
      @name = name
      @fields = fields
    end

    def flags
      @fields[:cli]
    end

    def list?
      @fields.dig(:value_type, :kind) == "list"
    end

    def types
      named(list? ? @fields.dig(:value_type, :of) : @fields[:value_type])
    end

    def default
      list? ? @fields[:default_list] : @fields[:default]
    end

    def default_note
      @fields[:default_note]
    end

    def choices
      @fields[:choices].map { |choice| choice[:value] }
    end

    def examples
      @fields[:examples]
    end

    def long_help
      @fields[:long_help]
    end

    # A value that may be absent is #null in a KDL file.
    private def named(type)
      case type[:kind]
      when "union" then type[:of].flat_map { |member| named(member) }
      when "option" then [*named(type[:of]), "null"]
      else [TYPES[type[:of].to_sym]]
      end
    end
  end

  def self.read(path = PATH)
    out, err, status = Open3.capture3("usage", "generate", "json", "--file", path)
    raise(Unreadable, "usage couldn't read #{path}: #{err}") unless status.success?

    new(JSON.parse(out, symbolize_names: true))
  end

  def initialize(fields)
    @root = Command.new(fields[:cmd])
    @options = fields.dig(:config, :props).map { |name, option| Option.new(name.to_s, option) }
  end

  attr_reader :options

  def command_names
    @root.subcommands.keys.map(&:to_s)
  end

  def command(name)
    @root.subcommands[name.to_sym] || raise(KeyError, "The spec has no command #{name}.")
  end
end

module PokaYokeMutation
  # A flag of PokaYokeMutation::Orchestrator::CLI::Usage::Flags, written as UsageSpec::Flag
  # writes a flag of the spec, with the default that pym gives its option.
  class TakenFlag
    BUILT_IN = ["-h --help", "--version"].freeze
    public_constant(:BUILT_IN)

    def self.of(flags)
      flags.map { |flag| new(flag) }
    end

    def initialize(flag)
      @flag = flag
    end

    def name
      plain? ? @flag.name : @flag.long_name
    end

    def signature
      return name if plain?

      words = [[@flag.short_name, name].compact.join(" ")]
      words << "<value>" unless @flag.switch?
      words << "repeated" if @flag.list?
      words << @flag.spellings.last if @flag.switch?
      words.join(" ")
    end

    def default
      return if plain? || @flag.switch?

      value = Orchestrator::Configure::Config::DEFAULTS[Orchestrator::Configure::Config::OPTIONS[@flag.option]]
      text = Array((value.nil? && @flag.convert == :number_or_none) ? Orchestrator::Configure::Origin::NONE : value)
      text.join(",") unless text.empty?
    end

    private def plain?
      @flag.is_a?(Orchestrator::CLI::Usage::PlainFlag)
    end
  end
end
