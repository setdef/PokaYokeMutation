# frozen_string_literal: true

require_relative("../test_helper")
require "strscan"
require_relative("workflow_functions")

# The part of GitHub's expression language that the workflows of this
# repository use: contexts such as `github.ref`, the literals `true`, `false`,
# `null`, whole numbers, and strings in single quotes, `!`, `==`, `!=`, `&&`,
# `||`, parentheses, `format`, `startsWith`, and `cancelled`, which reads the
# context's +cancelled+, true when someone canceled the run. A test gives a
# context and reads what an expression, or a value with `${{ }}` in it, comes
# to when GitHub evaluates it, so that the test checks what a workflow does
# and not how it is spelled.
#
# GitHub compares strings without regard to case, calls null, false, 0, and
# the empty string false, and gives `&&` and `||` one of their operands.
class WorkflowExpression
  # Raised for text that this class has no rule for.
  class Unsupported < StandardError
  end

  TOKEN = /\s*(?:(?<op>\|\||&&|==|!=|[!()])|(?<string>'(?:[^']|'')*')|(?<word>[\w.-]+)|(?<comma>,))/
  INTERPOLATION = /\$\{\{(.*?)\}\}/m
  # What GitHub counts as false.
  FALSY = [nil, false, 0, ""].freeze
  private_constant(:TOKEN, :INTERPOLATION, :FALSY)

  def self.evaluate(text, context)
    new(text, context).value
  end

  def self.render(text, context)
    text.gsub(INTERPOLATION) { text_of(evaluate(Regexp.last_match(1), context)) }
  end

  def self.text_of(value)
    value.nil? ? "" : value.to_s
  end

  def initialize(text, context)
    @scanner = StringScanner.new(text.strip)
    @context = context
    @tokens = []
    @tokens << next_token until @scanner.eos?
    @position = 0
  end

  def value
    disjunction.tap { raise(Unsupported, "Text after the expression: #{@tokens[@position..].inspect}") if peek }
  end

  private def next_token
    raise(Unsupported, "No rule for #{@scanner.rest.inspect}") unless @scanner.scan(TOKEN)

    %w[op string word comma].each { |name| return [name, @scanner[name]] if @scanner[name] }
  end

  private def peek
    @tokens[@position]
  end

  private def take
    @position += 1
    @tokens[@position - 1]
  end

  private def disjunction
    result = conjunction
    while take_operator("||")
      right = conjunction
      result = right if FALSY.include?(result)
    end
    result
  end

  private def conjunction
    result = comparison
    while take_operator("&&")
      right = comparison
      result = right unless FALSY.include?(result)
    end
    result
  end

  private def comparison
    result = negation
    while (operator = take_operator("==", "!="))
      same = same?(result, negation)
      result = (operator == "==") ? same : !same
    end
    result
  end

  private def negation
    take_operator("!") ? FALSY.include?(negation) : primary
  end

  private def take_operator(*operators)
    token = peek
    return unless token && token.first == "op" && operators.include?(token.last)

    take.last
  end

  private def primary
    kind, text = take
    case kind
    when "op" then grouped(text)
    when "string" then text[1..-2].gsub("''", "'")
    when "word" then word(text)
    else raise(Unsupported, "Unexpected #{text.inspect}")
    end
  end

  private def grouped(text)
    raise(Unsupported, "Unexpected #{text.inspect}") unless text == "("

    disjunction.tap { raise(Unsupported, "No closing parenthesis") unless take_operator(")") }
  end

  private def word(text)
    case text
    when "true" then true
    when "false" then false
    when "null" then nil
    when /\A\d+\z/ then Integer(text, 10)
    else take_operator("(") ? call(text) : @context.dig(*text.split(".").map(&:to_sym))
    end
  end

  private def call(name)
    return @context.fetch(:cancelled, false) if name == "cancelled" && take_operator(")")
    raise(Unsupported, "No function #{name}") unless WorkflowFunctions.known?(name)

    arguments = [disjunction]
    arguments << disjunction while take.first == "comma"
    WorkflowFunctions.call(name, arguments)
  end

  private def same?(left, right)
    (left.is_a?(String) && right.is_a?(String)) ? left.casecmp?(right) : left == right
  end
end
