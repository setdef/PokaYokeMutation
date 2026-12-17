# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/language_constructs/instrumenter/template/tags"

module PokaYokeMutation
  # Stands in for a parser of tags, with the tags of each template written by
  # hand: a test writes a template as its parts, in turn, where a string is
  # text, `[:code, " total "]` is the Ruby of a code tag, and
  # `[:comment, "# pym permit all "]` is a comment tag's comment. The tags
  # around them are text too: ["<p><%=", [:code, " total "], "%></p>\n"].
  class ::HandTags
    Tags = Orchestrator::LanguageConstructs::Instrumenter::Template::Tags
    private_constant(:Tags)

    def initialize
      @tags = {}
    end

    # The template's text, after recording its tags for #call.
    def template(*parts)
      text = +""
      found = { code: [], comment: [] }
      parts.each do |part|
        kind, content = part.is_a?(Array) ? part : [nil, part]
        found[kind] << ((text.bytesize)...(text.bytesize + content.bytesize)) if kind
        text << content
      end
      @tags[text] = Tags.new(code: found[:code], comments: found[:comment])
      text
    end

    # The template whose text is +text+, after recording that the parser
    # can't read its tags, for +reason+, on +line+.
    def unread(text, reason, line)
      @tags[text] = Tags.unread(reason, line)
      text
    end

    # The tags recorded for +text+.
    def call(text)
      @tags[text]
    end
  end
end
