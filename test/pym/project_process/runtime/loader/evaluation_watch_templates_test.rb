# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/loader/evaluation_watch"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks what the watch of evaluations gives the templates of the template
  # hooks, with templates of its own, on a stand-in for its TracePoint.
  class EvaluationWatchTemplatesTest < Minitest::Test
    parallelize_me!

    SHOW = "/app/views/show.html.erb"
    private_constant(:SHOW)

    # What the watch hears of an evaluation, with the code it compiled, whose
    # path is the file name that the evaluation gave.
    Trace = Data.define(:eval_script, :path, :lineno, :instruction_sequence)
    Compiled = Data.define(:path)
    public_constant(:Compiled, :Trace)

    def teardown
      FileUtils.remove_entry(@directory) if @directory
    end

    def templates(texts)
      @directory = Dir.mktmpdir
      SharedKernel::Protocol::Cache.write(@directory, {}, texts)
      ProjectProcess::Runtime::Templates::Cached.new(SharedKernel::Protocol::Cache.templates(@directory, nil))
    end

    def switched
      instrumented = "<%= (::PokaYokeMutation::Active.id == 1 ? (2) : (::PokaYokeMutation::Active.hit(1); (1))) %>\n"
      templates({ SHOW => SharedKernel::Protocol::Cache::TemplateText.new(text: "<%= 1 %>\n", instrumented:) })
    end

    def heard(templates, script, path)
      ProjectProcess::Runtime::Loader::EvaluationWatch.heard(
        Trace.new(script, "/gems/erb.rb", 1065, Compiled.new(path)), templates
      )
    end

    def test_code_compiled_under_a_templates_path_without_its_switches_is_recorded
      texts = switched
      heard(texts, "_erbout << 1", SHOW)

      assert_equal({ SHOW => "/gems/erb.rb:1065" }, texts.unswitched)
    end

    def test_with_no_template_the_compiled_code_is_not_asked_for
      trace = Trace.new("_erbout << 1", "/gems/erb.rb", 1065, nil)

      assert_nil(ProjectProcess::Runtime::Loader::EvaluationWatch.heard(trace, templates({})))
    end
  end
end
