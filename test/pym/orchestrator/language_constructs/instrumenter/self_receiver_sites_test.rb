# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/site_case")

# Ruby calls a private method through a receiver only when the receiver is the
# keyword self, so the switch goes on an enclosing node.
class SelfReceiverSitesTest < Minitest::Test
  include SiteCase

  def program(statement)
    <<~RUBY
      class C
        def initialize
          @x = 1
          @h = { k: 1 }
        end

        def go
          #{statement}
          [@x, @h]
        end

        private

        attr_accessor :x

        def [](key)
          @h[key]
        end

        def []=(key, value)
          @h[key] = value
        end
      end
      p((C.new.go rescue :private))
    RUBY
  end

  def assert_self_receiver(statement, holder)
    assert_site(program(statement), ["self", "C.new"], holder:)
  end

  def test_a_call
    assert_self_receiver("self.x = 2", Prism::CallNode)
  end

  def test_an_and_assignment_to_a_call
    assert_self_receiver("self.x &&= 2", Prism::CallAndWriteNode)
  end

  def test_an_operator_assignment_to_a_call
    assert_self_receiver("self.x += 1", Prism::CallOperatorWriteNode)
  end

  def test_an_or_assignment_to_a_call
    assert_self_receiver("self.x ||= 2", Prism::CallOrWriteNode)
  end

  def test_a_call_in_a_multiple_assignment
    assert_self_receiver("self.x, y = 2, 3", Prism::MultiWriteNode)
  end

  def test_an_and_assignment_to_an_index
    assert_self_receiver("self[:k] &&= 2", Prism::IndexAndWriteNode)
  end

  def test_an_operator_assignment_to_an_index
    assert_self_receiver("self[:k] += 1", Prism::IndexOperatorWriteNode)
  end

  def test_an_or_assignment_to_an_index
    assert_self_receiver("self[:k] ||= 2", Prism::IndexOrWriteNode)
  end

  def test_an_index_in_a_multiple_assignment
    # Ruby raises for a private []= through self in a multiple assignment,
    # with or without a red rabbit, so the program's output can't show a wrapped
    # self there. The place of the switch can.
    source = program("self[:k], y = 2, 3")
    red_rabbit = site_red_rabbit(source, 1, "self", "C.new")

    assert_switch_wraps(Prism::MultiWriteNode, instrumented(source, [red_rabbit]).source, red_rabbit)
  end
end
