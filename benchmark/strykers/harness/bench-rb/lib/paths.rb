# frozen_string_literal: true

require_relative "format"

module Logsum
  module_function

  NUMBER_SEGMENT = /\A\d+\z/
  UUID_SEGMENT = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i
  HASH_SEGMENT = /\A[0-9a-f]{16,}\z/i
  REFERER_PATTERN = %r{\Ahttps?://([^/:?#]+)}i

  KINDS = {
    "html" => "page",
    "htm" => "page",
    "css" => "style",
    "js" => "script",
    "mjs" => "script",
    "png" => "image",
    "jpg" => "image",
    "jpeg" => "image",
    "gif" => "image",
    "svg" => "image",
    "webp" => "image",
    "ico" => "image",
    "woff" => "font",
    "woff2" => "font",
    "json" => "data",
    "xml" => "data"
  }.freeze

  def normalize_segment(segment)
    return ":id" if NUMBER_SEGMENT.match?(segment)
    return ":uuid" if UUID_SEGMENT.match?(segment)
    return ":hash" if HASH_SEGMENT.match?(segment)

    segment
  end

  def limit_depth(path, depth)
    return path if depth == 0

    segments = split_all(path, "/")
    return path if segments.length <= depth + 1

    segments.first(depth + 1).join("/") + "/*"
  end

  def normalize_path(path)
    split_all(path, "/").map { |segment| normalize_segment(segment) }.join("/")
  end

  def extension_of(path)
    name = path[((path.rindex("/") || -1) + 1)..]
    dot = name.rindex(".")
    return "" if dot.nil?

    name[(dot + 1)..].downcase
  end

  def kind_of(path)
    return "page" if path.end_with?("/")
    return "api" if path.start_with?("/api/")

    KINDS.fetch(extension_of(path), "other")
  end

  def referer_host(referer)
    return "direct" if referer == ""

    match = REFERER_PATTERN.match(referer)
    return "other" if match.nil?

    match[1].downcase
  end
end
