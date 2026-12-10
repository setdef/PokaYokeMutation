# frozen_string_literal: true

# Before any other file of the gem, as in each of the gem's processes. The
# gemspec puts lib on the load path of the bundle.
require "pym/namespace"

require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"
require "pym/orchestrator/configure/types"

# The KDL Schema of the configuration file, written from the options that pym
# takes, so that the schema and the options can't differ.
#
#   ConfigSchema.of_pym.to_s # => "// The KDL Schema of .config/pym/config.kdl, ..."
class ConfigSchema
  PATH = "schemas/pym.config.kdl-schema.kdl"
  HEADER = [
    "// The KDL Schema of .config/pym/config.kdl, the configuration file of",
    "// Poka-Yoke Mutation. `rake config:schema` writes it from the options that",
    "// pym takes, and a test fails when the two differ.",
  ].freeze
  INDENT = "    "
  KDL_TYPES = { "web address": "string", "whole number": "number" }.freeze

  # One option: its name in kebab-case, whether it takes a list, the types of
  # its values, the values it takes when it takes only some, and the range of
  # the numbers it takes.
  Option = Data.define(:name, :list, :types, :choices, :range)
  public_constant(:PATH, :Option)
  private_constant(:HEADER, :INDENT, :KDL_TYPES)

  # The schema of the options that PokaYokeMutation::Orchestrator::Configure::Config::OPTIONS names, in
  # its order, with their kinds. The gem's constants are private, so it takes
  # them with const_get.
  def self.of_pym
    configure = PokaYokeMutation.const_get(:Orchestrator)::Configure
    origin = configure::Origin.kdl(PATH)
    kinds = configure::Types::KINDS
    options = configure::Config::OPTIONS.keys.map do |name|
      kind = kinds[name]
      Option.new(origin.spell(name), kind.list?, kind.types, kind.limits.choices, kind.limits.range)
    end
    new(options)
  end

  # Takes the options in the order the schema lists them.
  def initialize(options)
    @options = options
  end

  # The schema's text.
  def to_s
    info = ["info {", %(#{INDENT}title "The configuration file of Poka-Yoke Mutation"), "}"]
    "#{[*HEADER, 'document {', *indented(info + nodes(@options)), '}'].join("\n")}\n"
  end

  private def nodes(options)
    groups = options.group_by { |option| option.name.split(".", 2).first }
    groups.flat_map do |name, members|
      first = members.first
      next option_node(first) if members.one? && first.name == name

      group_node(name, members.map { |member| member.with(name: member.name.delete_prefix("#{name}.")) })
    end
  end

  private def option_node(option)
    counts = option.list ? ["min 0"] : ["min 1", "max 1"]
    # KDL 2 reserves the bare word null, so every type is quoted alike.
    types = option.types.map { |type| %("#{KDL_TYPES.fetch(type.to_sym, type)}") }
    value = ["value {", *indented([*counts, "type #{types.join(' ')}", *limits(option)]), "}"]
    ["node #{option.name} {", *indented(["max 1", *value]), "}"]
  end

  private def limits(option)
    range = option.range
    choices = ("enum #{option.choices.map(&:inspect).join(' ')}" unless option.choices.empty?)
    lower = (%(">=" #{range.begin}) if range)
    upper = (%("<=" #{range.end}) if range&.end)
    [choices, lower, upper].compact
  end

  private def group_node(name, members)
    children = ["children {", *indented(nodes(members)), "}"]
    ["node #{name} {", *indented(["value {", "#{INDENT}max 0", "}", *children]), "}"]
  end

  private def indented(lines)
    lines.map { |line| "#{INDENT}#{line}" }
  end
end
