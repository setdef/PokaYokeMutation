# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/template_project")

# Checks that each library that renders a template outside Rails gets the
# instrumented template, in processes of their own, so that the hooks change
# no library in this process.
class TemplatesProcessTest < Minitest::Test
  include TemplateProject

  parallelize_me!

  ORIGINAL = "<p>original</p>\n"
  # Prints a value as one line of JSON, which a test reads back.
  RED_RABBIT = "<p>mutant</p>\n"
  private_constant(:RED_RABBIT, :ORIGINAL)

  def rendered(gems, render, texts = { "show.html.erb": TEXT })
    views, cache = templates(texts)
    requires = gems.map { |gem| "require #{gem.inspect}\n" }
      .join
    [JSON.parse(run_program("#{installed(views, cache)}#{requires}#{both(render)}", gems:).first)]
  end

  def show
    'File.join(VIEWS, "show.html.erb")'
  end

  def test_erb_given_the_text_that_a_read_in_text_mode_gives
    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[erb], "ERB.new(File.read(#{show})).result"))
  end

  # A read in text mode keeps a CRLF on Linux and macOS and turns it into a
  # LF on Windows, and either text gets the instrumented template read the
  # same way. What a read gives here is what it gives in the program.
  def test_erb_given_a_templates_text_with_crlf_as_this_system_reads_it
    views, cache = templates({ "show.html.erb": TEXT.sub("\n", "\r\n") })
    line_end = File.read(File.join(views, "show.html.erb")).end_with?("\r\n") ? "\r\n" : "\n"
    program = "#{installed(views, cache)}require \"erb\"\n#{both("ERB.new(File.read(#{show})).result")}"

    expected = [ORIGINAL, RED_RABBIT].map { |text| text.sub("\n", line_end) }

    assert_equal(expected, JSON.parse(run_program(program, gems: %w[erb]).first))
  end

  def test_erb_given_the_bytes_of_a_binary_read_with_its_options
    render = "ERB.new(File.binread(#{show}), trim_mode: \"-\").result.force_encoding(Encoding::UTF_8)"

    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[erb], render))
  end

  def test_erb_loaded_before_the_hooks_is_hooked_too
    views, cache = templates({ "show.html.erb": TEXT })
    program = "require \"erb\"\n#{installed(views, cache)}#{both("ERB.new(File.read(#{show})).result")}"

    assert_equal([ORIGINAL, RED_RABBIT], JSON.parse(run_program(program, gems: %w[erb]).first))
  end

  def test_erubi_given_the_text_and_no_path
    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[erubi], "eval(Erubi::Engine.new(File.read(#{show})).src)"))
  end

  def test_erubi_given_the_text_and_the_templates_path
    render = "eval(Erubi::Engine.new(File.read(#{show}), filename: #{show}).src)"

    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[erubi], render))
  end

  def test_tilt_with_erb_from_the_templates_path
    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[tilt erb], "Tilt::ERBTemplate.new(#{show}).render"))
  end

  def test_tilt_with_erubi_from_the_templates_path
    assert_equal([[ORIGINAL, RED_RABBIT]], rendered(%w[tilt erubi], "Tilt::ErubiTemplate.new(#{show}).render"))
  end

  # Each file is read by Tilt, which gives its path, so each gets its own
  # instrumented template though their texts are the same.
  def test_tilt_tells_two_templates_with_the_same_text_apart
    texts = { "show.html.erb": TEXT, "edit.html.erb": TEXT }
    views, cache = templates(texts, %i[show.html.erb])
    render = "%w[show edit].map { |name| Tilt::ERBTemplate.new(File.join(VIEWS, name + \".html.erb\")).render }"
    program = "#{installed(views, cache)}require \"tilt\"\nrequire \"erb\"\n#{both(render)}"

    rendered = JSON.parse(run_program(program, gems: %w[tilt erb]).first)

    assert_equal([[ORIGINAL, ORIGINAL], [RED_RABBIT, ORIGINAL]], rendered)
  end

  def actionview(texts, selected, names)
    views, cache = templates(texts, selected)
    setup = "require \"action_view\"\nVIEW = ActionView::Base.with_empty_template_cache.with_view_paths([VIEWS])\n"
    render = "#{names.inspect}.map { |name| VIEW.render(template: name).to_str }"
    JSON.parse(run_program("#{installed(views, cache)}#{setup}#{both(render)}", gems: %w[actionview]).first)
  end

  # ActionView takes the tag of an encoding out of the text before its
  # engine sees it, so only the handler, which gets the file's text and its
  # path, can tell which template it is.
  def test_actionview_through_its_handler_for_erb_with_an_encoding_tag
    rendered = actionview({ "show.html.erb": "<%# encoding: utf-8 %>#{TEXT}" }, %i[show.html.erb], %w[show])

    assert_equal([[ORIGINAL], [RED_RABBIT]], rendered)
  end

  def test_actionview_keeps_the_text_of_a_template_that_no_pattern_matches
    rendered = actionview({ "show.html.erb": TEXT, "edit.html.erb": TEXT }, %i[show.html.erb], %w[show edit])

    assert_equal([[ORIGINAL, ORIGINAL], [RED_RABBIT, ORIGINAL]], rendered)
  end
  # Runs a test that renders nothing, and then one that renders the
  # template, and prints the static bucket and each test's.
  TWO_TESTS = <<~RUBY
    require "erb"
    module PokaYokeMutation
      recorder = ProjectProcess::Runtime::RECORDER
      recorder.poka_yoke_started(:first)
      recorder.poka_yoke_finished(:passed)
      recorder.poka_yoke_started(:second)
      ERB.new(File.read(File.join(VIEWS, "show.html.erb"))).result
      recorder.poka_yoke_finished(:passed)
      p [recorder.static.to_a, recorder.poka_yokes.transform_values(&:to_a)]
    end
  RUBY
  private_constant(:TWO_TESTS)

  # A template compiles at its first render, inside the test that renders
  # it, and its switches record their hits there and nowhere else.
  def test_a_templates_hits_land_in_the_poka_yoke_that_renders_it
    views, cache = templates({ "show.html.erb": TEXT })
    output = run_program("#{installed(views, cache)}#{TWO_TESTS}", gems: %w[erb]).first

    assert_equal("[[], {first: [], second: [1]}]\n", output)
  end
end
