# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/template_project")

# Checks, in processes of their own, what the template hooks do with a path
# that a library gives an engine in each form, and in a Ractor other than the
# main one.
class TemplatesPathsProcessTest < Minitest::Test
  include TemplateProject

  parallelize_me!

  ORIGINAL = "<p>original</p>\n"
  RED_RABBIT = "<p>mutant</p>\n"
  # Renders a template in a Ractor, where the watch for new methods and the
  # lookup of a text both run.
  RACTOR = <<~RUBY
    require "erb"
    ractor = Ractor.new(File.read(File.join(VIEWS, "show.html.erb"))) do |text|
      Class.new { def initialize; end }
      ERB.new(text).src.include?("PokaYokeMutation")
    end
    puts ractor.value
  RUBY
  private_constant(:RED_RABBIT, :ORIGINAL, :RACTOR)

  # The path names the file, so the copy of a template that no pattern matches
  # keeps its text, whether the path comes as keywords, in a Hash, or as a
  # Pathname.
  def copy_through_erubi(filename)
    texts = { "show.html.erb": TEXT, "edit.html.erb": TEXT }
    views, cache = templates(texts, %i[show.html.erb])
    render = <<~RUBY
      %w[show edit].map do |name|
        path = File.join(VIEWS, name + ".html.erb")
        eval(Erubi::Engine.new(File.read(path), #{filename}).src)
      end
    RUBY
    program = "#{installed(views, cache)}require \"erubi\"\nrequire \"pathname\"\n#{both(render)}"

    JSON.parse(run_program(program, gems: %w[erubi]).first)
  end

  def test_erubi_given_the_path_of_a_copy_in_a_hash_keeps_the_copys_text
    assert_equal([[ORIGINAL, ORIGINAL], [RED_RABBIT, ORIGINAL]], copy_through_erubi("{ filename: path }"))
  end

  def test_erubi_given_the_path_of_a_copy_as_a_pathname_keeps_the_copys_text
    assert_equal([[ORIGINAL, ORIGINAL], [RED_RABBIT, ORIGINAL]], copy_through_erubi("filename: Pathname(path)"))
  end

  # A Ractor other than the main one can't reach the templates, so what it
  # compiles keeps its text.
  def test_a_template_that_another_ractor_compiles_keeps_its_text
    views, cache = templates({ "show.html.erb": TEXT })

    assert_equal("false\n", run_program("#{installed(views, cache)}#{RACTOR}", gems: %w[erb]).first)
  end
end
