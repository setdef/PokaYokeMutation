# frozen_string_literal: true

require_relative "errors"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  METHODS = %w[GET HEAD POST PUT DELETE PATCH OPTIONS CONNECT TRACE].freeze

  LINE_PATTERN =
    /\A(\S+) (\S+) (\S+) \[([^\]]+)\] "([^"]*)" (\d{3}) (\d+|-) "([^"]*)" "([^"]*)" (\d+(?:\.\d+)?)\z/
  REQUEST_PATTERN = %r{\A([A-Z]+) (\S+) (HTTP/\d(?:\.\d)?)\z}
  IPV4_PATTERN = /\A(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})\z/
  HOSTNAME_PATTERN = /\A[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\z/

  def ipv4?(text)
    IPV4_PATTERN.match?(text)
  end

  def parse_host(text)
    match = IPV4_PATTERN.match(text)
    unless match.nil?
      match.captures.each do |octet|
        raise LogParseError, "bad address \"#{text}\"" if octet.to_i > 255
      end
      return text
    end
    raise LogParseError, "bad host \"#{text}\"" unless HOSTNAME_PATTERN.match?(text)

    text.downcase
  end

  def dash_to_empty(text)
    text == "-" ? "" : text
  end

  def parse_status(text)
    status = text.to_i
    raise LogParseError, "status #{status} is outside 100 to 599" if status < 100 || status > 599

    status
  end

  def parse_bytes(text)
    return 0 if text == "-"

    text.to_i
  end

  def strip_query(path)
    index = path.index("?")
    return path if index.nil?

    path[0, index]
  end

  def parse_request(text)
    match = REQUEST_PATTERN.match(text)
    raise LogParseError, "bad request \"#{text}\"" if match.nil?

    method = match[1]
    raise LogParseError, "unknown method \"#{method}\"" unless METHODS.include?(method)

    path = match[2]
    raise LogParseError, "bad path \"#{path}\"" if !path.start_with?("/") && path != "*"

    { method: method, path: strip_query(path), protocol: match[3] }
  end

  def parse_line(line, line_number)
    match = LINE_PATTERN.match(line)
    raise LogParseError, "line does not match the access-log format" if match.nil?

    request = parse_request(match[5])
    LogEntry.new(
      line_number: line_number,
      host: parse_host(match[1]),
      user: dash_to_empty(match[3]),
      timestamp: parse_timestamp(match[4]),
      method: request[:method],
      path: request[:path],
      protocol: request[:protocol],
      status: parse_status(match[6]),
      bytes: parse_bytes(match[7]),
      referer: dash_to_empty(match[8]),
      agent: dash_to_empty(match[9]),
      seconds: match[10].to_f
    )
  end

  def blank?(line)
    line.strip == ""
  end

  def comment?(line)
    line.start_with?("#")
  end

  def parse_lines(lines, parse = method(:parse_line))
    entries = []
    errors = []
    lines.each_with_index do |line, index|
      next if blank?(line) || comment?(line)

      begin
        entries.push(parse.call(line, index + 1))
      rescue LogParseError => error
        errors.push(LineError.new(line_number: index + 1, message: error.message))
      end
    end
    { entries: entries, errors: errors }
  end
end
