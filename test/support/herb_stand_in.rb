# frozen_string_literal: true

require_relative("../test_helper")

module PokaYokeMutation
  # Stands in for Herb, with Herb's answers to each template of the tag
  # parser contract written by hand, as Herb 0.11.3 gave them with the
  # options that `Instrumentation::HerbTags` passes, and records the options
  # of each parse.
  class ::HerbStandIn
    Result = Data.define(:value, :errors)
    Document = Data.define(:children)
    Node = Data.define(:type, :tag_opening, :content)
    Token = Data.define(:value, :range)
    Span = Data.define(:from, :to)
    Error = Data.define(:message, :location)
    Location = Data.define(:start)
    Position = Data.define(:line)
    # Herb gives a literal node for the text between tags.
    LITERAL = Node.new(type: "AST_LITERAL_NODE", tag_opening: nil, content: nil)
    UNCLOSED = Error.new(
      message: "ERB tag `<%` at (2:0) is missing closing `%>`.",
      location: Location.new(start: Position.new(line: 2))
    )
    private_constant(:Document, :Error, :LITERAL, :Location, :Node, :Position, :Result, :Span, :Token, :UNCLOSED)

    attr_reader :options

    def initialize
      @options = []
    end

    def parse(text, **options)
      @options << options
      nodes, errors = answers[text]
      Result.new(value: Document.new(children: nodes), errors:)
    end

    private def answers
      [
        [
          "<p><%= a + b -%></p>\n<% if x %>\n<%== y =%>\n<%- end %>\n",
          tags(["<%=", 6, 13], ["<%", 23, 29], ["<%==", 36, 39], ["<%-", 46, 51]),
        ],
        ["<%# pym permit all %>\n<%= a %>", tags(["<%#", 3, 19], ["<%=", 25, 28])],
        ["<%% a %>\n<%= b %>", tags(["<%%", 3, 6], ["<%=", 12, 15])],
        ["é <%= a %>", tags(["<%=", 6, 9])],
        ["<p>\n<% a ", [tags(["<%", 6, 9]).first, [UNCLOSED]]],
      ].to_h
    end

    private def tags(*openings)
      [openings.flat_map { |opening, from, to| [LITERAL, node(opening, from, to)] }, []]
    end

    private def node(opening, from, to)
      type = (opening == "<%#") ? "AST_ERB_COMMENT_NODE" : "AST_ERB_CONTENT_NODE"
      content = Token.new(value: nil, range: Span.new(from:, to:))
      Node.new(type:, tag_opening: Token.new(value: opening, range: nil), content:)
    end
  end
end
