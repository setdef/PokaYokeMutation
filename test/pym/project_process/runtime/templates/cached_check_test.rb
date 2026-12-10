# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter/switch"
require "pym/project_process/runtime/templates/cached"
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks that the templates refuse what the loading check refuses: a template
  # compiled from its text, and a text that two templates share.
  class TemplatesCachedCheckTest < Minitest::Test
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

    def test_the_check_refuses_a_template_compiled_without_its_switches
      texts = show
      texts.compiled("_buf << (a + b)", SHOW, "/gems/erb.rb:10")

      assert_raises(ProjectProcess::Runtime::Templates::Error) { texts.check }
    end

    def test_the_check_refuses_a_text_that_two_templates_share
      texts = templates(SHOW.to_sym => ["<%= 1 %>\n", "<%= 2 %>\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])
      texts.text("<%= 1 %>\n", nil, "ERB.new")

      error = assert_raises(ProjectProcess::Runtime::Templates::Error) { texts.check }

      assert_equal({ [SHOW, EDIT] => "ERB.new" }, error.shared)
    end

    def test_the_check_passes_templates_that_rendered_from_their_instrumented_text
      assert_nil(show.check)
    end
  end
end
