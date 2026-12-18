# frozen_string_literal: true

module Logsum
  module_function

  STATUS_TEXT = {
    200 => "OK",
    201 => "Created",
    204 => "No Content",
    206 => "Partial Content",
    301 => "Moved Permanently",
    302 => "Found",
    304 => "Not Modified",
    400 => "Bad Request",
    401 => "Unauthorized",
    403 => "Forbidden",
    404 => "Not Found",
    429 => "Too Many Requests",
    500 => "Internal Server Error",
    502 => "Bad Gateway",
    503 => "Service Unavailable",
    504 => "Gateway Timeout"
  }.freeze

  def describe_status(code)
    text = STATUS_TEXT[Integer(code, 10, exception: false)]
    text.nil? ? code : "#{code} #{text}"
  end
end
