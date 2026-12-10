# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter/switch"
require "pym/project_process/runtime/templates/cached"
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks how a project process finds a template's instrumented text from the
  # text and the path that a library gives it, and what it records of the
  # templates that rendered without it.
  class TemplatesCachedTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    SHOW = "/app/views/show.html.erb"
    EDIT = "/app/views/edit.html.erb"
    SWITCHED = "<p><%= (::PokaYokeMutation::Active.id == 1 ? (a - b) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + b))) %></p>"
    private_constant(:EDIT, :SHOW, :SWITCHED)

    def teardown
      FileUtils.remove_entry(@directory) if @directory
    end

    def templates(**texts)
      @directory = Dir.mktmpdir
      pairs = texts.to_h { |path, (text, instrumented)| [path.to_s, SharedKernel::Protocol::Cache::TemplateText.new(text:, instrumented:)] }
      SharedKernel::Protocol::Cache.write(@directory, {}, pairs)
      ProjectProcess::Runtime::Templates::Cached.new(SharedKernel::Protocol::Cache.templates(@directory, nil))
    end

    def show(text = "<p><%= a + b %></p>\n", instrumented = "#{SWITCHED}\n")
      templates(SHOW.to_sym => [text, instrumented])
    end

    def test_the_switch_is_the_one_that_every_switch_calls
      assert_equal(Instrumenter::Switch::ACTIVE, ProjectProcess::Runtime::Templates::Cached::SWITCH)
    end

    def test_a_templates_text_without_a_path_gets_its_instrumented_text
      assert_equal("#{SWITCHED}\n", show.text("<p><%= a + b %></p>\n", nil, "ERB.new"))
    end

    def test_a_templates_text_with_its_path_gets_its_instrumented_text
      assert_equal("#{SWITCHED}\n", show.text("<p><%= a + b %></p>\n", SHOW, "Tilt"))
    end

    def test_text_of_no_template_gets_nothing
      assert_nil(show.text("<p><%= a * b %></p>\n", nil, "ERB.new"))
    end

    # The path names the file, so a copy of a template elsewhere stays the copy.
    def test_a_templates_text_with_the_path_of_another_file_gets_nothing
      assert_nil(show.text("<p><%= a + b %></p>\n", "/app/views/copy.html.erb", "Tilt"))
    end

    # The template was edited after the orchestrator read it.
    def test_a_templates_path_with_other_text_gets_nothing
      assert_nil(show.text("<p><%= a * b %></p>\n", SHOW, "Tilt"))
    end

    # A library that read the copy at its path hands the same string to its
    # engine, with no path.
    def test_a_text_that_got_nothing_at_its_path_gets_nothing_without_one
      texts = show
      text = +"<p><%= a + b %></p>\n"
      texts.text(text, "/app/views/copy.html.erb", "Tilt")

      assert_equal([nil, "#{SWITCHED}\n"], [texts.text(text, nil, "ERB.new"), texts.text(text.dup, nil, "ERB.new")])
    end

    def test_two_templates_with_the_same_text_get_nothing_without_a_path_and_are_recorded
      texts = templates(SHOW.to_sym => ["<%= 1 %>\n", "<%= 2 %>\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])

      assert_nil(texts.text("<%= 1 %>\n", nil, "ERB.new"))
      assert_equal({ [SHOW, EDIT] => "ERB.new" }, texts.shared)
    end

    def test_two_templates_with_the_same_text_each_get_their_own_with_their_paths
      texts = templates(SHOW.to_sym => ["<%= 1 %>\n", "<%= 2 %>\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])

      assert_equal(["<%= 2 %>\n", "<%= 3 %>\n"], [SHOW, EDIT].map { |path| texts.text("<%= 1 %>\n", path, "Tilt") })
      assert_empty(texts.shared)
    end

    def test_the_first_library_that_gave_a_shared_text_without_a_path_is_kept
      texts = templates(SHOW.to_sym => ["<%= 1 %>\n", "<%= 2 %>\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])
      texts.text("<%= 1 %>\n", nil, "ERB.new")
      texts.text("<%= 1 %>\n", nil, "Erubi::Engine.new")

      assert_equal({ [SHOW, EDIT] => "ERB.new" }, texts.shared)
    end

    def test_a_template_compiled_without_its_switches_is_recorded_with_where
      texts = show
      texts.compiled("_buf << (a + b)", SHOW, "/gems/erb.rb:10")

      assert_equal({ SHOW => "/gems/erb.rb:10" }, texts.unswitched)
    end

    def test_a_template_compiled_with_its_switches_is_not_recorded
      texts = show
      texts.compiled("_buf << (#{SWITCHED})", SHOW, "/gems/erb.rb:10")

      assert_empty(texts.unswitched)
    end

    def test_a_template_with_no_switch_is_not_recorded_however_it_compiled
      texts = show("<p>Hi</p>\n", "<p>Hi</p>\n")
      texts.compiled("_buf << '<p>Hi</p>'", SHOW, "/gems/erb.rb:10")

      assert_empty(texts.unswitched)
    end

    def test_code_compiled_under_another_name_is_not_recorded
      texts = show
      texts.compiled("_buf << (a + b)", "(erb)", "/gems/erb.rb:10")

      assert_empty(texts.unswitched)
    end

    def test_the_first_place_a_template_compiled_without_its_switches_is_kept
      texts = show
      texts.compiled("1", SHOW, "/gems/erb.rb:10")
      texts.compiled("1", SHOW, "/gems/tilt.rb:20")

      assert_equal({ SHOW => "/gems/erb.rb:10" }, texts.unswitched)
    end

    def test_a_cache_with_templates_has_some_and_none_has_none
      assert_equal([true, false], [show.any?, ProjectProcess::Runtime::Templates::Cached.none.any?])
    end
  end
end
