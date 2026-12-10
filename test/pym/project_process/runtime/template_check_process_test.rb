# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/template_project")

# Checks that the loading check names a template that rendered from its text,
# in a process of its own, whose watch of evaluations hears the code that an
# engine compiled.
class TemplateCheckProcessTest < Minitest::Test
  include TemplateProject

  parallelize_me!

  # Compiles the template with ERB's compiler, which no hook reaches, and
  # runs the code under the template's path, as an engine with no hook would,
  # then prints the line of the check's message that names the template.
  UNHOOKED = <<~RUBY
    require "erb"
    module PokaYokeMutation
      path = File.join(VIEWS, "show.html.erb")
      compiler = ERB::Compiler.new(nil)
      compiler.put_cmd = compiler.insert_cmd = "_erbout.<<"
      compiler.pre_cmd = ["_erbout = +''"]
      compiling = __LINE__ + 1
      eval(compiler.compile(File.read(path)).first, binding, path)
      begin
        ProjectProcess::Runtime::Loader.check
      rescue ProjectProcess::Runtime::Templates::Error => error
        puts error.message.lines[1], "  \#{path}, compiled at -e:\#{compiling}"
      end
    end
  RUBY
  private_constant(:UNHOOKED)

  def test_a_template_that_an_engine_with_no_hook_compiled_fails_the_check
    views, cache = templates({ "show.html.erb": TEXT })
    named, expected = run_program("#{installed(views, cache)}#{UNHOOKED}", gems: %w[erb]).first.lines(chomp: true)

    assert_equal(expected, named)
  end
end
