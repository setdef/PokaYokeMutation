# frozen_string_literal: true

require_relative("../test_helper")
require_relative("running_syntax")
require_relative("silent_policy")
require_relative("site_programs")
require "pym/orchestrator/language_constructs/error_simulator/walk"
require "pym/orchestrator/language_constructs/instrumenter"
require "pym/orchestrator/language_constructs/instrumenter/template/source"
require "pym/orchestrator/language_constructs/instrumenter/template/splicing"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # The template tests' counterpart of SiteCase and ConstructErrorsSites. The
  # instrumented template must have the original's lines, render with no red rabbit
  # active what the original renders, and with each red rabbit active what the
  # template with only that change made renders, through each engine that the
  # template is written for. SitePrograms runs each rendering, as a program
  # that compiles the template with each engine and prints what each renders.
  #
  # A test writes a template as its text and the Ruby of its code tags, in
  # turn, starting with text: ["<p><%=", " total ", "%></p>\n"] is the template
  # "<p><%= total %></p>\n" with one tag, whose Ruby is " total ". That gives
  # the ranges of the tags' Ruby by hand, as a parser of templates would.
  module ::TemplateSites
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:ErrorSimulator, :Instrumenter)

    # The syntax of the Ruby of a template.
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:RedRabbit)

    SYNTAX = RunningSyntax::SYNTAX.with(script: :partial)
    # One pool for every test, with a work per worker of 1 byte, so that it
    # parses even the smallest template, and one that parses in this process.
    POOL = Instrumenter::Parsing::Pool.new(2, SYNTAX, 1)
    ALONE = Instrumenter::Parsing::Pool.new(1, SYNTAX)
    # The pool serves one file at a time, and the tests run in threads.
    LOCK = Mutex.new
    # Each engine, and the Ruby that renders the template TEMPLATE through it.
    # ActionView's handler compiles with a subclass of Erubi, whose compiled
    # code writes to @output_buffer, and whose class reads one setting of
    # ActionView's Template. The program loads that subclass and no more of
    # ActionView, with a stand-in for the setting and for the buffer, which
    # escapes nothing, as no engine here escapes for a template that has no
    # `<%==`: the tests compare what branches of one template render, and the
    # compiled code is ActionView's.
    ENGINES = {
      erubi: "eval(Erubi::Engine.new(TEMPLATE).src, binding)",
      capture_block: "eval(Erubi::CaptureBlockEngine.new(TEMPLATE).src, binding).to_s",
      action_view: "(@output_buffer = Buffer.new; " \
        "eval(ActionView::Template::Handlers::ERB::Erubi.new(TEMPLATE).src, binding).to_s)",
      erb: 'ERB.new(TEMPLATE, trim_mode: "-").result(binding)',
    }.freeze
    # What every program loads first: the engines, from the folders where this
    # process found them, since a program runs without RubyGems.
    PRELUDE = <<~RUBY
      $LOAD_PATH.unshift(%<erubi>p, %<action_view>p)
      require "erb"
      require "erubi"
      require "erubi/capture_block"
      module ActionView
        class Template
          def self.frozen_string_literal = false
        end
      end
      require "action_view/template/handlers/erb/erubi"
      class Buffer
        def initialize = @text = +""
        def safe_append=(value)
          @text << value.to_s
        end
        alias_method :append=, :safe_append=
        alias_method :safe_expr_append=, :safe_append=
        def to_s = @text
      end
    RUBY
    private_constant(:ALONE, :ENGINES, :LOCK, :POOL, :PRELUDE, :SYNTAX)

    Minitest.after_run { POOL.stop }

    def self.folder(feature)
      path = $LOAD_PATH.resolve_feature_path(feature)&.last or raise(LoadError, "This process can't find #{feature}.")
      path.delete_suffix("/#{feature}.rb")
    end

    FOLDERS = { erubi: folder("erubi"), action_view: folder("action_view/template/handlers/erb/erubi") }.freeze
    private_constant(:FOLDERS)

    # The template whose text and tags' Ruby alternate in +parts+.
    def template(*parts)
      offsets = parts.each_with_object([0]) { |part, ends| ends << (ends.last + part.bytesize) }
      tags = offsets.each_cons(2).with_index.filter_map { |(from, to), index| (from...to) if index.odd? }
      Instrumenter::Template::Source.new(text: parts.join, tags:)
    end

    # Every red rabbit that the error simulator makes of the Ruby of +source+
    # with +simulated_errors+.
    def template_red_rabbits(source, simulated_errors)
      parsed = ErrorSimulator::ParsedFile.of("case.erb", SYNTAX.parse(source.ruby))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, policy: SilentPolicy.of).red_rabbits
    end

    # A red rabbit that replaces the +occurrence+ of +needle+ in the template's text
    # with +replacement+, counted from 0.
    def template_red_rabbit(source, id, needle, replacement, occurrence = 0)
      bytes = source.text.b
      start_offset = occurrence.succ.times.reduce(-1) { |acc, _elem| bytes.index(needle.b, acc + 1) }
      end_offset = start_offset + needle.bytesize
      RedRabbit.new(id:, file: "case.erb", construct_name: "Case", start_offset:, end_offset:, replacement:)
    end

    # The template instrumented with +red_rabbits+, with the same result whether a
    # pool of parse workers or this process parses the plain red rabbits.
    def instrumented_template(source, red_rabbits)
      alone = Instrumenter::Template::Splicing.new(source, ALONE).instrument(red_rabbits)
      pooled = LOCK.synchronize { Instrumenter::Template::Splicing.new(source, POOL).instrument(red_rabbits) }

      assert_equal(alone, pooled, "A pool of parse workers gives another result.")
      alone
    end

    # Checks +source+ with +red_rabbits+, rendered as +rendering+ says, with the
    # keywords of +rendered+: each red rabbit that got a switch renders as the
    # template with only its change made, and, with +visible+, renders
    # something else than the original. Returns the instrumentation's result.
    def assert_template(source, red_rabbits, visible: true, **rendering)
      result = instrumented_template(source, red_rabbits)
      switched = red_rabbits - result.skipped.map(&:red_rabbit)

      assert_equal(source.text.count("\n"), result.source.count("\n"), "The instrumented template has other lines.")
      assert_renders_like_its_red_rabbits(source.text, result.source, switched, visible:, **rendering)
      result
    end

    # The ID and reason of each red rabbit of +result+ that got no switch.
    def template_skips(result)
      result.skipped.map { |skip| [skip.red_rabbit.id, skip.reason] }
    end

    def assert_renders_like_its_red_rabbits(text, instrumented, red_rabbits, visible: true, **rendering)
      edited = red_rabbits.flat_map { |red_rabbit| [[red_rabbit.edit(text)], [instrumented, red_rabbit.id]] }
      original, unswitched, *runs = rendered([[text], [instrumented], *edited], **rendering)

      assert_equal(original, unswitched, "With no red rabbit active:\n#{instrumented}")
      red_rabbits.zip(runs.each_slice(2)) do |red_rabbit, (changed, switched)|
        refute_equal(original, changed, "Mutant #{red_rabbit.id} changes nothing that the template renders.") if visible

        assert_equal(changed, switched, "With red rabbit #{red_rabbit.id} active:\n#{instrumented}")
      end
    end

    # What each of +programs+, the text of a template and the red rabbit to make
    # active, renders through +engines+.
    def rendered(programs, locals: "", engines: ENGINES.keys)
      sources = programs.map { |text, active| [program(text.dup.force_encoding(Encoding::UTF_8), locals, engines), active] }
      SitePrograms.new.results(sources)
    end

    def program(text, locals, engines)
      renders = engines.map do |engine|
        "begin\n  print(#{engine.to_s.dump}, \": \", #{ENGINES[engine]}, \"\\n\")\n" \
          "rescue StandardError, ScriptError => error\n  " \
          "print(#{engine.to_s.dump}, \": \", error.class, \"\\n\")\nend\n"
      end
      [format(PRELUDE, **FOLDERS), "TEMPLATE = #{text.dump}\n", locals, *renders].join("\n")
    end
  end
end
