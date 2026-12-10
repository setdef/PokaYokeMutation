# frozen_string_literal: true

# A value as KDL 2 writes it: a number as it is, a boolean as #true or
# #false, and a string quoted, as a raw string when it holds a quote or a
# backslash, and as a multi-line raw string when it holds a line feed, whose
# lines stay as they are.
#
#   KdlLiteral.string(%(scope "lib")) # => %(#"scope "lib""#)
module KdlLiteral
  # A number, a boolean, or a string, as KDL writes it.
  def self.value(value)
    case value
    when true, false then "##{value}"
    when String then string(value)
    else value.to_s
    end
  end

  # The text as a KDL string.
  def self.string(text)
    return raw(text, %("""), "\n") if text.include?("\n")
    return raw(text, '"', "") if text.match?(/["\\]/)

    %("#{text}")
  end

  # A raw string ends at its quotes followed by its hashes, so it takes one
  # hash more than the longest run of hashes after a quote in the text.
  def self.raw(text, quotes, line_feed)
    runs = text.scan(/"(#*)/).map { |(hashes)| hashes.size }
    hashes = "#" * ((runs.max || 0) + 1)
    "#{hashes}#{quotes}#{line_feed}#{text}#{line_feed}#{quotes}#{hashes}"
  end
  private_class_method(:raw)
end
