# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/suites_ruby")
require "json"

# Checks the words that `pym serve` takes, and that it answers on
# standard output and on nothing else until standard input ends.
class CLIServeTest < Minitest::Test
  parallelize_me!

  include CLIProject

  def frame(id, name, **params)
    text = JSON.generate({ jsonrpc: "2.0", id:, method: name, params: })
    "Content-Length: #{text.bytesize}\r\n\r\n#{text}"
  end

  def serve(*words, input: "")
    pym("serve", *words, stdin: StringIO.new(input.b))
  end

  def replies(outcome)
    texts = outcome.out.split(/Content-Length: \d+\r\n\r\n/)
    texts.shift
    texts.map { |text| JSON.parse(text, symbolize_names: true) }
  end

  def test_it_answers_configure_on_standard_output_and_ends_with_status_zero_when_its_input_ends
    outcome = serve("stdio", input: frame(1, "configure"))

    assert_equal(
      [0, "", [{ jsonrpc: "2.0", id: 1, result: { version: "0.4.0" } }]],
      [outcome.status, outcome.err, replies(outcome)]
    )
  end

  def test_the_options_after_the_separator_are_those_of_a_run
    outcome = serve("stdio", "--", "--timeout-ms", "soon", input: frame(1, "configure"))

    assert_equal(
      [-32_000, true],
      replies(outcome).first[:error].then { |error| [error[:code], error[:message].include?("soon")] }
    )
  end

  def test_no_channel_or_two_is_a_mistake_in_the_command_line
    one = "pym serve takes one channel, stdio or socket."
    mistakes = { [] => one, %w[stdio stdio] => one }

    mistakes.each do |words, line|
      outcome = serve(*words)

      assert_equal([2, %(#{line} Run "pym help serve" for the flags.\n)], [outcome.status, outcome.err], words.inspect)
    end
  end

  def test_a_port_that_is_a_word_says_that_it_goes_after_the_flag
    outcome = serve("socket", "4242")

    assert_equal(
      [2, "The port of pym serve socket goes after --port, as in pym serve socket --port 4242."],
      [outcome.status, outcome.err.lines.first.chomp.delete_suffix(' Run "pym help serve" for the flags.')]
    )
  end

  def test_any_other_word_after_socket_is_one_channel_too_many
    outcome = serve("socket", "localhost")

    assert_equal(
      [2, true],
      [outcome.status, outcome.err.start_with?("pym serve takes one channel, stdio or socket.")]
    )
  end

  def test_a_file_after_the_separator_is_a_mistake
    outcomes = [%w[--config-file stryker.config.json], %w[stryker.config.json]].map do |words|
      serve("stdio", "--", *words).then { |outcome| [outcome.status, outcome.err.lines.first[/\A.*?\.(?= )/]] }
    end

    assert_equal(
      [[2, "pym serve doesn't take words after --."], [2, %(pym serve doesn't take the word "stryker.config.json".)]],
      outcomes
    )
  end

  def test_a_run_flag_that_doesnt_exist_is_a_mistake_with_the_nearest_flag
    outcome = serve("stdio", "--", "--concurency", "2")

    assert_equal(
      [2, true],
      [outcome.status, outcome.err.start_with?("Unknown flag --concurency. Did you mean --concurrency?")]
    )
  end

  def test_a_flag_of_the_socket_is_a_mistake_for_stdio
    [%w[--port 1], %w[--address localhost]].each do |flags|
      outcome = serve("stdio", *flags)

      assert_equal(
        [2, true],
        [outcome.status, outcome.err.start_with?("pym serve stdio doesn't take --port or --address")],
        flags.inspect
      )
    end
  end

  def test_a_flag_that_doesnt_exist_before_the_separator_is_a_mistake
    outcome = serve("stdio", "--verbose")

    assert_equal([2, true], [outcome.status, outcome.err.start_with?("Unknown flag --verbose.")])
  end

  def test_help_says_how_to_serve_and_what_it_answers
    [%w[serve --help], %w[help serve]].each do |argv|
      outcome = pym(*argv)

      assert_equal(
        [0, true],
        [outcome.status, outcome.out.include?("Answer an editor's requests on standard input and output")],
        argv.inspect
      )
    end
  end

  def test_a_misspelled_command_suggests_serve
    assert_includes(pym("serv").err, 'Did you mean "serve"?')
  end

  def test_discover_gives_the_red_rabbits_of_the_files_in_scope_and_writes_nothing_else_to_standard_output
    files = { "lib/cart.rb": "def total(a, b) = a + b\n", "lib/tax.rb": "RATE = 2 * 3\n" }
    input = frame(1, "configure") + frame(2, "discover", files: [{ path: "lib/cart.rb" }])
    outcome = pym("serve", "stdio", files:, env: SuitesRuby::ENVIRONMENT, pipeline: nil, stdin: StringIO.new(input.b))
    discovered = replies(outcome).last.dig(:result, :files)

    assert_equal([0, [:"lib/cart.rb"], true], [outcome.status, discovered.keys, discovered.values.first[:mutants].any?])
  end
end
