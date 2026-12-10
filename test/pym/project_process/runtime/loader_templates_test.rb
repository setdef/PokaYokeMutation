# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime/loader"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks what the template hooks get from the cache, and when the loader
  # installs them, with a stand-in for the hooks where they would be
  # installed, so that this process's libraries stay as they are.
  #
  # This class runs serially because its tests replace the hooks' templates and the record of evaluated files, which
  # every thread shares.
  class LoaderTemplatesTest < Minitest::Test
    TEXT = "<p><%= :loader_templates_test %></p>\n"
    SWITCHED = "<p><%= (::PokaYokeMutation::Active.id == 1 ? (:mutant) : " \
      "(::PokaYokeMutation::Active.hit(1); (:loader_templates_test))) %></p>\n"
    private_constant(:SWITCHED, :TEXT)

    # Hooks that start from a cache with a template or none, and record
    # whether they were installed.
    class Hooks
      attr_reader :started, :installed

      def initialize(templates)
        @templates = templates
      end

      def start(directory)
        @started = directory
      end

      def any?
        @templates
      end

      def install
        @installed = true
      end
    end

    def teardown
      ProjectProcess::Runtime::Templates.start(cache)
      FileUtils.remove_entry(@folder) if @folder
    end

    def cache(templates = {})
      @folder ||= Dir.mktmpdir
      directory = Dir.mktmpdir(nil, @folder)
      SharedKernel::Protocol::Cache.write(directory, {}, templates)
      directory
    end

    def started
      template = SharedKernel::Protocol::Cache::TemplateText.new(text: TEXT, instrumented: SWITCHED)
      ProjectProcess::Runtime::Templates.start(
        cache({ "/app/views/show.html.erb": template }.transform_keys(&:to_s)),
        nil
      )
    end

    def test_a_cache_with_a_template_starts_the_hooks_with_it
      started

      assert_predicate(ProjectProcess::Runtime::Templates, :any?)
    end

    def test_a_cache_with_no_template_starts_the_hooks_with_none
      ProjectProcess::Runtime::Templates.start(cache, nil)

      refute_predicate(ProjectProcess::Runtime::Templates, :any?)
    end

    def test_a_templates_text_gets_its_instrumented_template
      started

      assert_equal(SWITCHED, ProjectProcess::Runtime::Templates.text(TEXT, nil, "ERB.new"))
    end

    # A library that gave the template's path has chosen what its engine
    # gets, and an inner call ends with the outer one still in force.
    def test_inside_named_a_text_without_a_path_gets_nothing_until_it_ends
      started
      hooks = ProjectProcess::Runtime::Templates
      inside = hooks.named { [hooks.named { :inner }, hooks.text(TEXT, nil, "ERB.new")] }

      assert_equal([:inner, nil, SWITCHED], [*inside, hooks.text(TEXT, nil, "ERB.new")])
    end

    # A library that fails to compile a template leaves no later template
    # without its instrumented template.
    def test_a_text_without_a_path_gets_its_instrumented_template_after_a_block_raised_inside_named
      started
      hooks = ProjectProcess::Runtime::Templates
      assert_raises(ArgumentError) { hooks.named { raise(ArgumentError, "syntax error") } }

      assert_equal(SWITCHED, hooks.text(TEXT, nil, "ERB.new"))
    end

    # The path names the template whoever asks, so a library inside another
    # that gave the path gets the instrumented template for it.
    def test_inside_named_a_text_with_its_path_gets_its_instrumented_template
      started
      hooks = ProjectProcess::Runtime::Templates

      assert_equal(SWITCHED, hooks.named { hooks.text(TEXT, "/app/views/show.html.erb", "Tilt") })
    end

    def test_what_is_not_text_gets_nothing
      started

      assert_nil(ProjectProcess::Runtime::Templates.text(nil, nil, "ERB.new"))
    end

    # The record of evaluated files starts empty, whatever a test before
    # this one evaluated.
    def checked
      started
      ProjectProcess::Runtime::Loader::EvaluationWatch.start([])
    end

    def test_the_loading_check_refuses_a_template_compiled_from_its_text
      checked
      ProjectProcess::Runtime::Templates::CACHED.compiled("_erbout << 1", "/app/views/show.html.erb", "-e:4")

      error = assert_raises(ProjectProcess::Runtime::Templates::Error) { ProjectProcess::Runtime::Loader.check([]) }
      assert_equal({ "/app/views/show.html.erb": "-e:4" }.transform_keys(&:to_s), error.unswitched)
    end

    def test_the_loading_check_passes_templates_that_rendered_from_their_instrumented_text
      checked

      assert_empty(ProjectProcess::Runtime::Loader.check([]))
    end

    def test_the_loader_installs_the_hooks_for_a_cache_with_a_template
      hooks = Hooks.new(true)
      ProjectProcess::Runtime::Loader.hook("/cache", hooks)

      assert_equal(["/cache", true], [hooks.started, hooks.installed])
    end

    def test_the_loader_installs_no_hook_for_a_cache_with_no_template
      hooks = Hooks.new(false)
      ProjectProcess::Runtime::Loader.hook("/cache", hooks)

      assert_equal(["/cache", nil], [hooks.started, hooks.installed])
    end
  end
end
