# frozen_string_literal: true

require_relative("../../../../../support/template_sites")
require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator"
require "pym/orchestrator/source_text/text"

module PokaYokeMutation
  # The errors of each language construct make the red rabbits of a template in its Ruby, at the
  # template's offsets.
  class TemplateRedRabbitsTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    include TemplateSites

    parallelize_me!

    # A scaffold's list, as its text and the Ruby of its tags in turn.
    LIST = [
      "<h1><%=",
      " title.upcase ",
      "%></h1>\n<%",
      " if items.size > 0 && paid ",
      "%>\n  <ul>\n  <%",
      " items.each do |item| ",
      "-%>\n    <li><%=",
      " item * 2 ",
      "%> é</li>\n  <%",
      " end ",
      "-%>\n  </ul>\n<%",
      " else ",
      "%>\n  <p><%=",
      ' "None" ',
      "%></p>\n<%",
      " end ",
      "%>\n",
    ].freeze
    private_constant(:LIST)

    # A scaffold's list, with the errors of every language construct. Each red rabbit that got a switch
    # renders as its change does, though the locals hide what some change, and
    # the one that empties the if's branch, which spans tags, gets none.
    def test_the_errors_of_every_language_construct_on_a_list
      source = template(*LIST)
      red_rabbits = template_red_rabbits(source, ErrorSimulator::ALL)
      locals = "title = 'Shop'\nitems = [1, 2]\npaid = true\n"
      result = assert_template(source, red_rabbits, locals:, visible: false)

      assert_equal([14, [[2, :no_switch_site]]], [red_rabbits.size, template_skips(result)])
    end

    # A red rabbit's offsets are the template's, so its location, which the log
    # counts in the template's text, is at the template's line and column, here
    # after a character of two bytes on its line.
    def test_a_red_rabbits_location_is_in_the_template
      source = template("<ul>\n  <li>é <%=", " item * 2 ", "%></li>\n</ul>\n")
      red_rabbit = template_red_rabbits(source, [ErrorSimulator::Constructs::ArithmeticOperator]).first
      location = red_rabbit.location_in(Orchestrator::SourceText::Text.new(source.text))

      assert_equal(
        [[2, 13], [2, 21]],
        [location.start, location.end].map do |position|
          [position.line, position.column]
        end
      )
    end
  end
end
