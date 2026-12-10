# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  class SyntaxTest < Minitest::Test
    parallelize_me!

    UNKNOWN_RUBY_MESSAGE = "pym parses your files with Prism #{Prism::VERSION}, " \
      "which can't parse the syntax of Ruby 9.9.9. " \
      "Run your poka-yokes on Ruby 3.3 to 4.1, " \
      "or install a release of pym whose Prism parses the syntax of Ruby 9.9.9.".freeze
    IT = "[1].each { it }\n"
    private_constant(:IT, :UNKNOWN_RUBY_MESSAGE)

    def syntax(ruby_version)
      SharedKernel::LanguageConstructs::Syntax.new(ruby_version:)
    end

    def test_parse_reads_the_syntax_of_the_given_ruby
      reads = %w[3.3.7 4.0.2].map { |ruby| syntax(ruby).parse(IT).value.inspect }

      assert_equal([false, true], reads.map { |tree| tree.include?("ItLocalVariableReadNode") })
    end

    # A numbered parameter beside `it` is a call of a method `it` under Ruby
    # 3.3, and an error from Ruby 3.4 on.
    def test_lex_reads_the_syntax_of_the_given_ruby
      lexed = %w[3.3.7 4.0.2].map { |ruby| syntax(ruby).lex("1.times { _1 + it }\n").errors.empty? }

      assert_equal([true, false], lexed)
    end

    # A layout's yield, as an ERB template's Ruby holds it, is valid only in a
    # partial script.
    def test_a_partial_script_may_yield_at_its_top_level
      parses = %i[whole partial].map do |script|
        SharedKernel::LanguageConstructs::Syntax.new(ruby_version: RUBY_VERSION, script:).parse("yield;").success?
      end

      assert_equal([false, true], parses)
    end

    def test_a_syntax_reads_a_whole_script_unless_it_is_told_otherwise
      assert_equal(:whole, syntax("4.0.2").script)
    end

    def test_its_words_give_it_back
      syntaxes = %i[whole partial].map { |script| SharedKernel::LanguageConstructs::Syntax.new(ruby_version: "4.0.2", script:) }

      assert_equal(
        [[%w[4.0.2 whole], %w[4.0.2 partial]], syntaxes],
        [syntaxes.map(&:words), syntaxes.map { |each| SharedKernel::LanguageConstructs::Syntax.read(each.words) }]
      )
    end

    def test_words_that_end_after_the_ruby_version_give_the_syntax_of_a_whole_script
      assert_equal(syntax("4.0.2"), SharedKernel::LanguageConstructs::Syntax.read("4.0.2"))
    end

    def test_the_syntax_keeps_the_version_it_was_given
      assert_equal("3.4.1", syntax("3.4.1").ruby_version)
    end

    def test_parse_raises_for_a_ruby_that_prism_does_not_know
      error = assert_raises(SharedKernel::LanguageConstructs::UnknownSyntaxError) { syntax("9.9.9").parse("p 1\n") }

      assert_equal(UNKNOWN_RUBY_MESSAGE, error.message)
    end

    # The refusal names the Rubies from 3.3 to 4.1, so a Prism that parses
    # another range fails this test until the refusal names that range.
    def test_prism_parses_the_syntax_of_the_rubies_that_the_refusal_names_and_no_other
      parses = %w[3.2.0 3.3.0 4.1.0 4.2.0].map do |ruby|
        syntax(ruby).parse("p 1\n")
        true
      rescue SharedKernel::LanguageConstructs::UnknownSyntaxError
        false
      end

      assert_equal([false, true, true, false], parses)
    end

    def test_lex_raises_for_a_ruby_that_prism_does_not_know
      assert_raises(SharedKernel::LanguageConstructs::UnknownSyntaxError) { syntax("9.9.9").lex("p 1\n") }
    end
  end
end
