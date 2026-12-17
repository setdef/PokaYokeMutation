# frozen_string_literal: true

require_relative("../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../support/template_instrumentation")
require_relative("../support/template_project")
require "json"

module PokaYokeMutation
  # Checks that a template that the instrumentation made reaches a project
  # process through the cache, and that each red rabbit takes effect there
  # when an engine renders the template from its file: what the orchestrator
  # writes is what the hooks read.
  class InstrumentedTemplateProcessTest < Minitest::Test
    include TemplateInstrumentation
    include TemplateProject

    parallelize_me!

    # TemplateProject's teardown, which removes its folders, comes before
    # InstrumentationProject's, which removes the project.
    def teardown
      super
      FileUtils.remove_entry(@root)
    end

    def test_each_red_rabbit_of_a_template_takes_effect_in_a_process_that_renders_it_through_erubi
      # TemplateProject's template, which comes later, hides TemplateInstrumentation's.
      write("app/total.html.erb", @tags.template("<p><%=", [:code, " a + b "], "%></p>\n"))
      cache = folder
      instrumented_templates(%w[app/total.html.erb]).cached.write(cache)
      path = File.join(@root, "app/total.html.erb")
      render = "a = 3; b = 2; eval(Erubi::Engine.new(File.read(#{path.inspect}), filename: #{path.inspect}).src)"
      program = "#{installed(File.dirname(path), cache)}require \"erubi\"\n#{both(render)}"

      assert_equal(["<p>5</p>\n", "<p>1</p>\n"], JSON.parse(run_program(program, gems: %w[erubi]).first))
    end
  end
end
