# frozen_string_literal: true

require_relative("../test_helper")

# The functions that take arguments in the part of GitHub's expression
# language that WorkflowExpression evaluates, given their arguments' values.
module WorkflowFunctions
  NAMES = %w[format startsWith].freeze
  private_constant(:NAMES)

  def self.known?(name)
    NAMES.include?(name)
  end

  def self.call(name, arguments)
    (name == "format") ? format(*arguments) : starts_with?(*arguments)
  end

  def self.format(text, *arguments)
    text.gsub(/\{(\d+)\}/) { WorkflowExpression.text_of(arguments[Integer(Regexp.last_match(1), 10)]) }
  end

  # GitHub compares strings without regard to case.
  def self.starts_with?(text, start)
    WorkflowExpression.text_of(text).downcase.start_with?(WorkflowExpression.text_of(start).downcase)
  end
end
