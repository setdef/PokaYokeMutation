# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks what the loading check's error says.
  class LoaderErrorTest < Minitest::Test
    parallelize_me!

    HEADING = "Ruby loaded these instrumented files without the loader's hook, so pym can't simulate errors in them:"
    EVALUATED = "Ruby ran the original code of these instrumented files, because code evaluated their text " \
      "with eval, instance_eval, class_eval, or module_eval, so pym can't simulate errors in them:"
    ADVICE = "Leave each of them out of scope with a pattern that starts with \"!\", " \
      "or load it with load or require instead, so that Ruby loads it through the loader's hook."
    private_constant(:ADVICE, :EVALUATED, :HEADING)

    def test_the_message_lists_each_file_on_a_line_of_its_own
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb", "/app/lib/receipt.rb"], nil)

      assert_equal("#{HEADING}\n  /app/lib/invoice.rb\n  /app/lib/receipt.rb", error.message)
    end

    def test_the_message_names_the_module_ahead_of_the_hook
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], Comparable)

      assert_equal("Comparable defines load_iseq ahead of the hook.", error.message.lines.last)
    end

    def test_a_module_with_no_name_is_given_as_it_inspects
      ahead = Module.new
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], ahead)

      assert_equal("#{ahead.inspect} defines load_iseq ahead of the hook.", error.message.lines.last)
    end

    def evaluated(**places)
      places.transform_keys(&:to_s)
    end

    def test_the_message_lists_each_evaluated_file_with_where_it_was_evaluated_and_what_to_do
      places = evaluated("/app/lib/discount.rb": "spec/discount_spec.rb:3", "/app/lib/rate.rb": "spec/rate_spec.rb:5")
      error = ProjectProcess::Runtime::Loader::Error.new([], nil, places)
      lines = [
        "  /app/lib/discount.rb, evaluated at spec/discount_spec.rb:3",
        "  /app/lib/rate.rb, evaluated at spec/rate_spec.rb:5",
      ]

      assert_equal([EVALUATED, *lines, ADVICE].join("\n"), error.message)
    end

    def test_the_message_lists_files_loaded_without_the_hook_before_evaluated_files
      places = evaluated("/app/lib/discount.rb": "spec/discount_spec.rb:3")
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], Comparable, places)
      lines = error.message.lines(chomp: true)

      assert_equal([HEADING, "Comparable defines load_iseq ahead of the hook.", EVALUATED], lines.values_at(0, 2, 3))
    end

    def test_the_message_shows_the_bytes_of_an_evaluated_files_name_that_are_not_utf8
      error = ProjectProcess::Runtime::Loader::Error.new(
        [],
        nil,
        { "/app/lib/caf\xE9.rb".b => "spec/caf\xE9_spec.rb:3".b }
      )

      assert_equal("  /app/lib/caf\\xE9.rb, evaluated at spec/caf\\xE9_spec.rb:3", error.message.lines(chomp: true)[1])
    end

    def test_the_error_keeps_a_frozen_copy_of_the_evaluated_files
      places = evaluated("/app/lib/discount.rb": "spec/discount_spec.rb:3")
      error = ProjectProcess::Runtime::Loader::Error.new([], nil, places)
      places.clear

      assert_equal([["/app/lib/discount.rb"], true], [error.evaluated.keys, error.evaluated.frozen?])
    end

    def test_an_error_built_without_evaluated_files_has_none
      assert_empty(ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], nil).evaluated)
    end

    def test_the_error_keeps_a_frozen_copy_of_the_files
      files = ["/app/lib/invoice.rb"]
      error = ProjectProcess::Runtime::Loader::Error.new(files, Comparable)
      files << "/app/lib/receipt.rb"

      assert_equal([["/app/lib/invoice.rb"], true, Comparable], [error.files, error.files.frozen?, error.ahead])
    end
  end
end
