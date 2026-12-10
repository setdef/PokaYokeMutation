# frozen_string_literal: true

require_relative("support/minitest_hook")
require_relative("test_helper")

# Whether the wrong form is the right helper with the hook's lines in a `setup`
# block, built from two snippets that a page gives.
class MinitestHookTest < Minitest::Test
  parallelize_me!

  RIGHT = <<~RUBY
    class TestCase
      parallelize

      # Connects.
      def before_setup
        connect
        super
      end
    end
  RUBY
  WRONG = <<~RUBY
    # In place of before_setup

    # Wrong: too late.
    setup do
      # The lines of before_setup, without its super.
    end
  RUBY
  PAGE = ["## With Minitest\n", "```ruby\n#{RIGHT}```\n", "```ruby\n#{WRONG}```\n"].join("\n").freeze
  private_constant(:PAGE, :RIGHT, :WRONG)

  def hook
    MinitestHook.new(DocSnippets.new(PAGE))
  end

  def test_the_right_form_is_the_snippet_that_the_page_gives
    assert_equal(RIGHT, hook.right)
  end

  def test_the_wrong_form_has_the_hooks_lines_in_a_setup_block_without_super
    expected = <<~RUBY
      class TestCase
        parallelize

        # Connects.
        setup do
          connect
        end
      end
    RUBY

    assert_equal(expected, hook.wrong)
  end
end
