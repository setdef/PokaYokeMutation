# frozen_string_literal: true

require_relative "aggregate"
require_relative "errors"
require_relative "filters"
require_relative "format"
require_relative "options"
require_relative "parser"
require_relative "render"
require_relative "tables"

module Logsum
  module_function

  Streams = Struct.new(:read_file, :out, :err, keyword_init: true)

  def split_lines(text)
    lines = split_all(text, "\n")
    lines.pop if lines.last == ""
    lines.map { |line| line.sub(/\r\z/, "") }
  end

  def file_error?(error)
    error.is_a?(SystemCallError)
  end

  def summary_of(text, options)
    parsed = parse_lines(split_lines(text))
    entries = apply_filters(parsed[:entries], build_filters(options))
    summarize(entries, parsed[:errors], options.top, options.bucket, options.normalize, options.depth)
  end

  def run(argv, streams)
    options = parse_options(argv)
    if options.help
      streams.out.call(usage + "\n")
      return 0
    end
    summary = summary_of(streams.read_file.call(options.file), options)
    tables = build_tables(options.sections, summary, options.top, options.min_count)
    streams.out.call(render(options.format, summary, tables))
    summary.errors.empty? ? 0 : 1
  rescue StandardError => error
    if error.is_a?(UsageError)
      streams.err.call("logsum: #{error.message}\n#{usage}\n")
      return 2
    end
    if file_error?(error)
      streams.err.call("logsum: cannot read file: #{error.message}\n")
      return 2
    end
    raise
  end

  def real_streams
    Streams.new(
      read_file: ->(path) { File.read(path, encoding: "UTF-8").scrub },
      out: ->(text) { $stdout.write(text) },
      err: ->(text) { $stderr.write(text) }
    )
  end
end
