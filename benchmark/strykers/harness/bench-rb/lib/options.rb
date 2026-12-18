# frozen_string_literal: true

require_relative "errors"
require_relative "filters"
require_relative "format"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  SECTIONS = %w[
    status class method path host agent hour
    latency slow large errors type referer bandwidth peak errorrate session os avgtime weekday
  ].freeze
  FORMATS = %w[text json csv markdown].freeze
  DEFAULT_TOP = 10

  VALUE_OPTIONS = %w[
    --top -n --sections -s --format -f --bucket -b
    --method --status --host --slower-than --depth --min-count --path-prefix --since --until
  ].freeze

  def need_value(name, value)
    raise UsageError, "#{name} needs a value" if value.nil?

    value
  end

  def parse_whole_number(name, text, least)
    number = Float(text, exception: false)
    if text.strip == "" || number.nil? || !number.finite? || number != number.floor || number < least
      raise UsageError, "#{name} must be a whole number of at least #{least}, not \"#{text}\""
    end

    number.to_i
  end

  def parse_top(text)
    parse_whole_number("--top", text, 1)
  end

  def parse_sections(text)
    names = split_all(text, ",")
    names.each do |name|
      unless SECTIONS.include?(name)
        raise UsageError, "unknown section \"#{name}\"; choose from #{SECTIONS.join(", ")}"
      end
    end
    names
  end

  def parse_choice(name, text, choices)
    unless choices.include?(text)
      raise UsageError, "#{name} must be one of #{choices.join(", ")}, not \"#{text}\""
    end

    text
  end

  def default_options
    Options.new(
      file: "",
      sections: SECTIONS,
      top: DEFAULT_TOP,
      help: false,
      format: "text",
      bucket: "hour",
      methods: [],
      statuses: [],
      hosts: [],
      path_prefix: "",
      min_seconds: 0,
      normalize: false,
      no_bots: false,
      depth: 0,
      min_count: 1,
      since: "",
      until: ""
    )
  end

  def apply_value_option(options, name, value)
    case name
    when "--top", "-n"
      options.top = parse_top(value)
    when "--sections", "-s"
      options.sections = parse_sections(value)
    when "--format", "-f"
      options.format = parse_choice("--format", value, FORMATS)
    when "--bucket", "-b"
      options.bucket = parse_choice("--bucket", value, BUCKETS)
    when "--method"
      options.methods = parse_method_list(value)
    when "--status"
      options.statuses = parse_status_list(value)
    when "--host"
      options.hosts = parse_host_list(value)
    when "--slower-than"
      options.min_seconds = parse_min_seconds(value)
    when "--depth"
      options.depth = parse_whole_number("--depth", value, 0)
    when "--min-count"
      options.min_count = parse_whole_number("--min-count", value, 1)
    when "--path-prefix"
      options.path_prefix = value
    when "--since"
      options.since = value
    when "--until"
      options.until = value
    else
      raise UsageError, "unknown option \"#{name}\""
    end
  end

  def apply_argument(options, argv, index)
    argument = argv[index]
    if argument == "--help" || argument == "-h"
      options.help = true
      return 1
    end
    if argument == "--no-bots"
      options.no_bots = true
      return 1
    end
    if argument == "--normalize"
      options.normalize = true
      return 1
    end
    if VALUE_OPTIONS.include?(argument)
      apply_value_option(options, argument, need_value(argument, argv[index + 1]))
      return 2
    end
    raise UsageError, "unknown option \"#{argument}\"" if argument.start_with?("-")
    raise UsageError, "only one file may be given" if options.file != ""

    options.file = argument
    1
  end

  def parse_options(argv)
    options = default_options
    index = 0
    index += apply_argument(options, argv, index) while index < argv.length
    raise UsageError, "no file given" if !options.help && options.file == ""

    options
  end

  def usage
    [
      "Usage: logsum [options] FILE",
      "",
      "Options:",
      "  -s, --sections LIST   sections to print: #{SECTIONS.join(", ")} (default: all)",
      "  -n, --top N           rows per section (default: #{DEFAULT_TOP})",
      "  -f, --format NAME     #{FORMATS.join(", ")} (default: text)",
      "  -b, --bucket NAME     time bucket for the hour section: #{BUCKETS.join(", ")} (default: hour)",
      "      --method LIST     keep only these methods, such as GET,POST",
      "      --status LIST     keep only these statuses, such as 404 or 5xx",
      "      --host LIST       keep only these hosts",
      "      --slower-than S   keep only requests that took at least S seconds",
      "      --depth N         group paths by their first N segments (default: 0, all)",
      "      --min-count N     hide rows with fewer than N requests (default: 1)",
      "      --no-bots         drop requests from crawlers and spiders",
      "      --normalize       group paths such as /users/42 as /users/:id",
      "      --path-prefix P   keep only paths that start with P",
      "      --since TIME      keep requests at or after TIME (YYYY-MM-DD[THH:MM[:SS]])",
      "      --until TIME      keep requests before TIME",
      "  -h, --help            print this help"
    ].join("\n")
  end
end
