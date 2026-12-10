# frozen_string_literal: true

require_relative("../test_helper")
require "ferro/kdl"
require "json"
require "open3"

# What Usage's specification (https://usage.jdx.dev/spec/) doesn't allow in a
# spec. The usage command refuses a node or a property outside the
# specification's vocabulary as it reads the spec, so a spec that it can't
# read has that fault. It reads a type that the grammar of types doesn't have
# as a name of its own, and an older spelling of a type as the type, so a
# config property's type has a fault when it isn't written as the grammar
# writes it. Usage reads settings files in TOML, JSON, and YAML alone, so a
# config file in any other format has a fault.
#
#   UsageConformance.new("pym.usage.kdl").faults # => []
class UsageConformance
  FORMATS = { toml: "toml", json: "json", yaml: "yaml", yml: "yaml" }.freeze
  public_constant(:FORMATS)

  # Takes the path of the spec.
  def initialize(path)
    @path = path
  end

  # A sentence for each fault, or none.
  def faults
    out, status = Open3.capture2e("usage", "generate", "json", "--file", @path)
    return ["usage can't read #{@path}: #{out}"] unless status.success?

    config = JSON.parse(out, symbolize_names: true)[:config]
    type_faults(config[:props]) + file_faults(config[:files])
  end

  private def type_faults(props)
    written = written_types
    props.filter_map do |key, prop|
      type_fault(key, prop[:value_type] && UsageType.new(prop[:value_type]), written[key.to_s])
    end
  end

  private def type_fault(key, type, written)
    return unless type

    unknown = type.unknown
    return "The type of #{key} names #{unknown.join(' and ')}, which Usage's types don't have." if unknown.any?
    return if written == type.to_s

    "The type of #{key} is written #{written.inspect}, where Usage's grammar writes #{type.to_s.inspect}."
  end

  private def file_faults(files)
    files.filter_map do |file|
      path = file[:path]
      format = file[:format] || FORMATS[File.extname(path).delete_prefix(".").downcase.to_sym]
      next if FORMATS.value?(format)

      "The config file #{path} isn't TOML, JSON, or YAML, the formats that Usage reads."
    end
  end

  # Each config property's type as the spec writes it, which the usage
  # command's JSON gives only as it read it.
  private def written_types
    document = Ferro::Kdl::KdlDocument.parse(File.read(@path, encoding: Encoding::UTF_8))
    props = named(document.nodes, "config").flat_map { |block| named(block.children&.nodes.to_a, "prop") }
    props.to_h { |prop| [entry(prop, nil), entry(prop, "type")] }
  end

  private def named(nodes, name)
    nodes.select { |node| node.name.value == name }
  end

  # The value of the property with the name, or of the first argument for nil.
  private def entry(node, name)
    found = node.entries.find { |each| each.name&.value == name }
    found&.value&.as_string
  end
end

# A type that the usage command read, written as Usage's grammar of types
# writes it: list<T>, set<T>, map<K, V>, option<T>, and A|B around the names
# of its base types.
class UsageType
  BASES = %w[bool string int uint float path url duration object].freeze
  public_constant(:BASES)

  # Takes the type as the JSON of `usage generate json` gives it, with
  # symbols for names.
  def initialize(type)
    @kind = type[:kind]
    @of = type[:of]
  end

  # The names that aren't the names of Usage's base types.
  def unknown
    names.reject { |name| BASES.include?(name) }
  end

  def to_s
    case @kind
    when "base" then base_name(@of)
    when "map" then "map<#{base_name(@of.first)}, #{UsageType.new(@of.last)}>"
    when "union" then members.join("|")
    else "#{@kind}<#{UsageType.new(@of)}>"
    end
  end

  # The names of its base types.
  def names
    case @kind
    when "base" then [base_name(@of)]
    when "map" then [base_name(@of.first), *UsageType.new(@of.last).names]
    when "union" then members.flat_map(&:names)
    else UsageType.new(@of).names
    end
  end

  private def members
    @of.map { |member| UsageType.new(member) }
  end

  # usage reads a name it doesn't know as a type of its own, which its JSON
  # holds as {"custom": name}.
  private def base_name(base)
    base.is_a?(Hash) ? base[:custom] : base
  end
end
