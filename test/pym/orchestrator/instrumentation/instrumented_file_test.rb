# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/instrumentation/cached_files"
require "pym/orchestrator/instrumentation/instrumented_file"
require "pym/orchestrator/instrumentation/read_file"
require "pym/orchestrator/language_constructs/error_simulator/ignored"
require "pym/orchestrator/language_constructs/error_simulator/made"
require "pym/orchestrator/language_constructs/instrumenter/result"
require "pym/orchestrator/language_constructs/instrumenter/skip"

module PokaYokeMutation
  # Checks what each red rabbit that the instrumenter or the error simulator
  # left without a switch becomes: a result that says why.
  class InstrumentedFileTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    Instrumentation = Orchestrator::Instrumentation
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:ErrorSimulator, :Instrumentation, :Instrumenter)

    parallelize_me!

    include SampleValues

    READ = Instrumentation::ReadFile.new(path: "/app/lib/a.rb", name: "lib/a.rb", text: "a + b\n")
    NO_SWITCH = "pym can't build this red rabbit into your code at this place, so it can't run it through " \
      "your poka-yokes."
    NO_ONE_LINE = "pym can't write this red rabbit's change on one line, so it can't run the red rabbit through " \
      "your poka-yokes."
    CLOSES_TAG = "This red rabbit's change contains %>, where a template engine would end the tag, so pym can't " \
      "run the red rabbit through your poka-yokes."
    private_constant(:READ, :NO_SWITCH, :NO_ONE_LINE, :CLOSES_TAG)

    def numbered(id)
      red_rabbit.with(id:)
    end

    def skip(id, reason)
      Instrumenter::Skip.new(red_rabbit: numbered(id), reason:)
    end

    def file(skipped: [], ignored: [], switched: [], read: READ)
      made = ErrorSimulator::Made.new(red_rabbits: switched + skipped.map(&:red_rabbit), ignored:)
      Instrumentation::InstrumentedFile.of(read, made, Instrumenter::Result.new(source: "switched\n", skipped:))
    end

    def unrun_of(file)
      file.unrun.map { |result| [result.red_rabbit.id, result.status, result.status_reason] }
    end

    def test_a_red_rabbit_that_does_not_parse_has_the_status_compile_error_and_no_reason
      assert_equal([[1, "CompileError", nil]], unrun_of(file(skipped: [skip(1, :does_not_parse)])))
    end

    def test_a_red_rabbit_with_no_switch_site_is_ignored_with_the_reason_that_pym_cannot_build_it_there
      assert_equal([[1, "Ignored", NO_SWITCH]], unrun_of(file(skipped: [skip(1, :no_switch_site)])))
    end

    def test_a_red_rabbit_with_no_one_line_form_is_ignored_with_the_reason_that_pym_cannot_write_it_on_one_line
      assert_equal([[1, "Ignored", NO_ONE_LINE]], unrun_of(file(skipped: [skip(1, :no_one_line_form)])))
    end

    def test_a_red_rabbit_that_closes_a_tag_is_ignored_with_the_reason_that_the_engine_would_end_the_tag
      assert_equal([[1, "Ignored", CLOSES_TAG]], unrun_of(file(skipped: [skip(1, :closes_tag)])))
    end

    def test_a_red_rabbit_that_the_error_simulator_ignored_has_the_status_ignored_and_its_reason
      ignored = ErrorSimulator::Ignored.new(red_rabbit: numbered(2), reason: "the 1 is a flag")

      assert_equal([[2, "Ignored", "the 1 is a flag"]], unrun_of(file(ignored: [ignored])))
    end

    def test_the_results_of_the_skipped_red_rabbits_come_before_those_of_the_ignored_ones
      ignored = ErrorSimulator::Ignored.new(red_rabbit: numbered(1), reason: "why")
      found = file(skipped: [skip(2, :does_not_parse)], ignored: [ignored])

      assert_equal([2, 1], found.unrun.map { |result| result.red_rabbit.id })
    end

    def test_the_red_rabbits_that_got_a_switch_leave_out_the_skipped_ones
      found = file(skipped: [skip(2, :no_switch_site)], switched: [numbered(1)])

      assert_equal([1], found.red_rabbits.map(&:id))
    end

    def test_the_file_counts_every_red_rabbit_it_made_whether_or_not_it_got_a_switch
      ignored = ErrorSimulator::Ignored.new(red_rabbit: numbered(3), reason: "why")
      found = file(skipped: [skip(2, :no_switch_site)], ignored: [ignored], switched: [numbered(1)])

      assert_equal(3, found.red_rabbit_count)
    end

    # A project process serves an instrumented template only for the text it
    # was made from, so a template goes to the cache with its text, and a Ruby
    # file with its instrumented source alone.
    def test_the_cache_gets_a_templates_text_with_its_instrumented_template_and_a_ruby_files_instrumented_source
      template = Instrumentation::ReadFile.new(path: "/app/a.html.ERB", name: "app/a.html.ERB", text: "<%= a %>\n")
      contents = Instrumentation::CachedFiles.of([file, file(read: template)])

      assert_equal(
        [[["/app/lib/a.rb", "switched\n"]], [["/app/a.html.ERB", "<%= a %>\n", "switched\n"]]],
        [contents.sources.to_a, contents.templates.map { |path, entry| [path, entry.text, entry.instrumented] }]
      )
    end
  end
end
