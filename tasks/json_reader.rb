# frozen_string_literal: true

# Reads the members of one object that JSON.parse gave, as the kind each is
# documented to have, so that a member that is missing or of another kind
# raises where it is read, and no nil travels on from there. CriticFaults
# reads RubyCritic's report with it.
#
# === Examples
#
#   reader = JSONReader.new(JSON.parse('{"line": 7}'), "a smell's location", ArgumentError)
#   reader.integer("line") # => 7
#   reader.string("path")
#   # raises ArgumentError: a smell's location with no "path"
class JSONReader
  # +object+ is what JSON.parse gave. +subject+ says what the object is, as the
  # start of the message of an error: "a smell's location". +error+ is
  # the class of the error that a member that is missing or of another kind
  # raises.
  def initialize(object, subject, error)
    @object = object
    @subject = subject
    @error = error
  end

  # The String at +key+. Raises the error when +key+ is missing or holds
  # another kind.
  def string(key)
    value = value(key)
    return value if value.is_a?(String)

    refuse(key, value, "a String")
  end

  # The Integer at +key+. Raises the error when +key+ is missing or holds
  # another kind.
  def integer(key)
    value = value(key)
    return value if value.is_a?(Integer)

    refuse(key, value, "an Integer")
  end

  # The objects in the Array at +key+. Raises the error when +key+ is missing,
  # holds another kind, or holds an item that is not an object.
  def objects(key)
    items = value(key)
    refuse(key, items, "an Array") unless items.is_a?(Array)
    items.map { |item| item.is_a?(Hash) ? item : refuse(key, item, "an Array of objects") }
  end

  private def value(key)
    @object.fetch(key) { raise(@error, "#{@subject} with no #{key.inspect}") }
  end

  private def refuse(key, value, expected)
    raise(@error, "#{@subject} with #{key.inspect} as #{value.inspect}, not #{expected}")
  end
end
