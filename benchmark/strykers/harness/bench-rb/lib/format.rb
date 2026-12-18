# frozen_string_literal: true

module Logsum
  module_function

  # The order in which Node's localeCompare (ICU's root collation) puts the
  # printable ASCII characters, ignoring case: spaces, punctuation, symbols,
  # digits, then letters.
  COLLATION_ORDER = " _-,;:!?.'\"()[]{}@*/\\&#%`^+<=>|~$0123456789abcdefghijklmnopqrstuvwxyz"

  COLLATION_WEIGHTS = COLLATION_ORDER.each_char.with_index.to_h.freeze

  def locale_compare(a, b)
    collation_key(a) <=> collation_key(b)
  end

  def collation_key(text)
    characters = text.chars
    [
      characters.map { |character| COLLATION_WEIGHTS[character.downcase] || (1000 + character.ord) },
      characters.map { |character| (character == character.downcase) ? 0 : 1 }
    ]
  end

  def split_all(text, separator)
    parts = text.split(separator, -1)
    parts.empty? ? [""] : parts
  end

  def to_fixed(number, digits)
    format("%.#{digits}f", Rational(number).round(digits, half: :up))
  end

  def format_bytes(bytes)
    return "#{bytes} B" if bytes < 1024
    return "#{to_fixed(bytes.fdiv(1024), 1)} KiB" if bytes < 1024 * 1024
    return "#{to_fixed(bytes.fdiv(1024 * 1024), 1)} MiB" if bytes < 1024 * 1024 * 1024

    "#{to_fixed(bytes.fdiv(1024 * 1024 * 1024), 1)} GiB"
  end

  def format_percent(count, total)
    return "0.0%" if total == 0

    "#{to_fixed((count * 100).fdiv(total), 1)}%"
  end

  def format_seconds(seconds)
    return "#{to_fixed(seconds * 1000, 0)} ms" if seconds < 1

    "#{to_fixed(seconds, 2)} s"
  end

  def bar(count, most, width)
    return "" if most == 0

    "#" * (count.fdiv(most) * width).round
  end

  def format_duration(total_seconds)
    hours = total_seconds / 3600
    minutes = (total_seconds % 3600) / 60
    seconds = total_seconds % 60
    return "#{hours}h #{minutes.to_s.rjust(2, "0")}m #{seconds.to_s.rjust(2, "0")}s" if hours > 0
    return "#{minutes}m #{seconds.to_s.rjust(2, "0")}s" if minutes > 0

    "#{seconds}s"
  end

  def markdown_cell(text)
    text.gsub("|") { "\\|" }
  end

  def pad_left(text, width)
    text.rjust(width)
  end

  def pad_right(text, width)
    text.ljust(width)
  end

  def csv_field(text)
    return "\"#{text.gsub('"', '""')}\"" if /[",\n]/.match?(text)

    text
  end
end
