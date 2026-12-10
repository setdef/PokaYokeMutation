# frozen_string_literal: true

require_relative("../test_helper")
require "prism"
require_relative("heredoc_bodies")

# Makes the plain red rabbit for SiteCase: the original file with the source of
# the node that a red rabbit's switch wraps, with the edit made, in parentheses,
# as docs/contributors/design/mutant-placement.md defines it. It follows the placement
# design and not the instrumenter's code, so that it checks that code.
module PlainRedRabbits
  include HeredocBodies

  # The plain red rabbit of +red_rabbit+, whose switch wraps a node of the class
  # +holder+. An edit that replaces a heredoc's opener, and not its body,
  # also removes the body, which would otherwise be left in the file as code,
  # unless its replacement holds an opener that reads the body.
  #
  # The text in the parentheses keeps the node's lines, where the switch puts
  # it on one line, so that a wrong one-line form shows as a difference.
  def plain_red_rabbit(source, red_rabbit, holder)
    plains = holders(source, red_rabbit, holder).map { |node| wrapped(source, red_rabbit, node.location) }
    plains.find { |plain| Prism.parse(plain).success? }
  end

  def wrapped(source, red_rabbit, location)
    bodies = red_rabbit.replacement.include?("<<") ? [] : heredoc_bodies(source, red_rabbit)
    changes = [
      [location.end_offset, location.end_offset, ")"],
      *bodies.map { |body| [body.begin, body.end, ""] },
      [red_rabbit.start_offset, red_rabbit.end_offset, red_rabbit.replacement],
      [location.start_offset, location.start_offset, "("],
    ]
    changed(source, changes)
  end

  # The nodes of the class +holder+ in +source+ that could hold the switch of
  # +red_rabbit+, by the placement design, innermost first: each one whose range
  # holds the edit, or holds the opener of a heredoc whose body holds the
  # edit. The switch goes on the innermost one that can stand in
  # parentheses, so the switch of a red rabbit that changes an elsif, an
  # IfNode inside its if, wraps the whole if.
  def holders(source, red_rabbit, holder)
    nodes = nodes_in(Prism.parse(source).value)
    openers = openers_around(source, red_rabbit, nodes)
    holders = nodes.select { |node| node.is_a?(holder) && holds?(node.location, red_rabbit, openers) }
    holders.sort_by { |node| node.location.length }
  end

  def openers_around(source, red_rabbit, nodes)
    heredocs = nodes.select { |node| heredoc?(node) }
    edit = (red_rabbit.start_offset)...(red_rabbit.end_offset)
    around = heredocs.select { |heredoc| heredoc_body(source, heredoc, heredocs).cover?(edit) }
    around.map(&:location)
  end

  def holds?(location, red_rabbit, openers)
    red_rabbit.inside?(location) || openers.any? { |opener| within?(opener, location) }
  end

  def within?(inner, outer)
    outer.start_offset <= inner.start_offset && inner.end_offset <= outer.end_offset
  end

  # +source+ with each of +changes+ made, each a range of its bytes and the
  # text that replaces them. The last change in the file goes first, so that
  # every range still holds what it held in +source+. Of changes at one
  # offset, the one listed first goes first, and so ends up last.
  def changed(source, changes)
    ordered = changes.each_with_index.sort_by { |(start_offset, _end_offset, _text), index| [-start_offset, index] }
    bytes = ordered.reduce(source.b) do |acc, ((start_offset, end_offset, text), _index)|
      acc.byteslice(0, start_offset) + text.b + acc.byteslice(end_offset..)
    end
    bytes.force_encoding(source.encoding)
  end
end
