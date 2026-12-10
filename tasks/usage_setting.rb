# frozen_string_literal: true

require_relative("kdl_literal")

# One option of the configuration file as pym.usage.kdl writes it: its flag
# in the flagset of pym verify's options, and the option itself in the config
# block.
#
#   setting.flag_lines # => ['  flag "--andon <RATE>" default="none" help="The miss rate ..."']
class UsageSetting < Data.define(:key, :flag, :kind, :default, :flag_default, :choices, :patterns, :prose)
  USAGE_TYPES = { string: "string", "web address": "url", number: "float", "whole number": "uint", boolean: "bool" }
    .freeze
  NULL = "null"
  NONE = "none"
  private_constant(:USAGE_TYPES, :NULL, :NONE)

  # The flag's lines in the flagset, with its choices when it takes one value.
  def flag_lines
    line = "  flag #{KdlLiteral.string(flag_words)} #{[*flag_properties, help_property].join(' ')}"
    return [line] if choices.empty? || kind.list?

    ["#{line} {", "    choices #{quoted(choices)}", "  }"]
  end

  # The prop's lines in the config block.
  def prop_lines
    head = ["prop #{KdlLiteral.string(key)} type=#{KdlLiteral.string(usage_type)}", *default_properties, help_property]
    body = [cli, %(source "kdl" #{KdlLiteral.string(key)}), *list_default, long_help, *choice_lines, *examples]
    ["  #{head.join(' ')} {", *body.map { |item| "    #{item}" }, "  }"]
  end

  # The type in Usage's grammar: option<T> for a value that may be absent, and
  # list<T> for a list.
  def usage_type
    types = kind.types
    named = types.filter_map { |type| USAGE_TYPES[type.to_sym] }
    union = named.join("|")
    union = "option<#{union}>" if types.include?(NULL)
    kind.list? ? "list<#{union}>" : union
  end

  private def flag_words
    names = [flag.short_name, flag.long_name].compact.join(" ")
    argument = flag.argument
    argument ? "#{names} <#{argument}>#{'...' if patterns}" : names
  end

  private def flag_properties
    [("var=#true" if flag.list?), (%(negate="#{flag.spellings.last}") if flag.switch?), flag_default_property].compact
  end

  # The flag's default: none for a switch, a list's values separated by
  # commas, and none, the word that the flag takes, for a value that may be
  # absent.
  private def flag_default_property
    return if flag.switch?

    value = (flag_default.nil? && kind.types.include?(NULL)) ? NONE : flag_default
    text = Array(value).join(",")
    "default=#{KdlLiteral.string(text)}" unless text.empty?
  end

  private def default_properties
    note = prose[:default_note]
    return ["default_note=#{KdlLiteral.string(note)}"] if note
    return [] if kind.list? || default.nil?

    ["default=#{KdlLiteral.value(default)}"]
  end

  private def list_default
    values = Array(default)
    return [] unless kind.list? && values.any? && !prose[:default_note]

    ["default #{quoted(values)}"]
  end

  private def help_property
    "help=#{KdlLiteral.string(prose[:help])}"
  end

  private def cli
    names = [flag.long_name, flag.short_name]
    "cli #{quoted(names.compact)}"
  end

  private def long_help
    "long_help #{KdlLiteral.string(prose[:long_help])}"
  end

  private def choice_lines
    return [] if choices.empty?

    helps = prose[:choices] || {}
    lines = choices.map do |choice|
      help = helps[choice.to_sym]
      "  choice #{KdlLiteral.string(choice)}#{" help=#{KdlLiteral.string(help)}" if help}"
    end
    ["choices {", *lines, "}"]
  end

  private def examples
    prose[:examples].map { |example| "example #{KdlLiteral.string(example)}" }
  end

  private def quoted(texts)
    strings = texts.map { |text| KdlLiteral.string(text) }
    strings.join(" ")
  end

  # @dynamic key, flag, kind, default, flag_default, choices, patterns, prose
end
