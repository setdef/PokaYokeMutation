# frozen_string_literal: true

require_relative("../../../support/rspec_project")

# Which spec files the RSpec adapter loads when it is given patterns for them,
# in processes of their own, run from the project's root as a project process
# runs. Each case changes RSpec's configuration for good, so each runs in a
# process of its own.
class RSpecFilesTest < Minitest::Test
  include RSpecProject

  parallelize_me!

  PROJECT = {
    ".rspec": "--require spec_helper\n",
    "spec/spec_helper.rb": "HELPED = true\n",
    "spec/a_spec.rb": "RSpec.describe('A') { it('rates') { nil } }\n",
    "plugins/cart/spec/c_spec.rb": "RSpec.describe('C') { it('rates') { nil } }\n",
    "plugins/cart/spec/d_spec.rb": <<~RUBY,
      RSpec.describe "D" do
        it("rates") { nil }
        it("is slow", :slow) { nil }
        it("is helped") { raise unless HELPED }
      end
    RUBY
  }.freeze
  PLUGINS = ["plugins/*/spec/*_spec.rb"].freeze
  EVERY_PLUGIN_EXAMPLE = ["C rates", "D rates", "D is slow", "D is helped"].freeze
  private_constant(:EVERY_PLUGIN_EXAMPLE, :PLUGINS, :PROJECT)

  def listed_names(root, files, environment = {})
    runner = "module PokaYokeMutation; " \
      "ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd, files: #{files.inspect}); end"
    program = "puts((#{runner}).load_poka_yokes.map(&:name))"
    run_in(root, program, environment).first.lines(chomp: true)
  end

  def test_the_files_that_the_patterns_match_replace_the_files_that_rspec_chooses
    assert_equal(EVERY_PLUGIN_EXAMPLE, listed_names(minitest_project(PROJECT), PLUGINS))
  end

  def test_a_pattern_that_starts_with_a_bang_leaves_out_the_files_that_the_patterns_before_it_match
    patterns = [*PLUGINS, "!plugins/cart/spec/d_spec.rb"]

    assert_equal(["C rates"], listed_names(minitest_project(PROJECT), patterns))
  end

  def test_with_no_patterns_the_files_are_those_that_rspec_chooses
    program = "module PokaYokeMutation; " \
      "puts(ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd).load_poka_yokes.map(&:name)); end"

    assert_equal(["A rates"], run_in(minitest_project(PROJECT), program).first.lines(chomp: true))
  end

  def test_a_pattern_in_dot_rspec_that_would_find_other_files_adds_none
    project = PROJECT.merge(".rspec": "--require spec_helper\n--pattern spec/**/*_spec.rb\n")

    assert_equal(EVERY_PLUGIN_EXAMPLE, listed_names(minitest_project(project), PLUGINS))
  end

  def test_a_file_that_spec_opts_names_is_left_out
    names = listed_names(minitest_project(PROJECT), PLUGINS, { SPEC_OPTS: "spec/a_spec.rb" })

    assert_equal(EVERY_PLUGIN_EXAMPLE, names)
  end

  def test_the_other_options_of_rspec_still_apply
    names = listed_names(minitest_project(PROJECT), PLUGINS, { SPEC_OPTS: "--tag ~slow" })

    assert_equal(["C rates", "D rates", "D is helped"], names)
  end

  def test_the_options_that_dot_rspec_requires_are_loaded_before_the_spec_files
    program = <<~RUBY
      module PokaYokeMutation
        runner = ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd, files: #{PLUGINS.inspect})
        id = runner.load_poka_yokes.find { |test| test.name == "D is helped" }.id
        puts(runner.run([id], bail: false, observer: Heard.new))
      end
    RUBY

    output = run_in(minitest_project(PROJECT), program).first

    assert_equal("started ./plugins/cart/spec/d_spec.rb[1:3]", output.lines.first.chomp)
  end

  def test_no_pattern_that_matches_a_file_loads_nothing_and_raises_nothing
    assert_empty(listed_names(minitest_project(PROJECT), ["nowhere/*_spec.rb"]))
  end

  def test_an_empty_list_loads_nothing_and_raises_nothing
    assert_empty(listed_names(minitest_project(PROJECT), []))
  end

  def test_a_file_that_two_patterns_match_loads_once_and_the_files_load_in_the_order_of_their_paths
    patterns = ["plugins/*/spec/d_spec.rb", "plugins/*/spec/*_spec.rb"]

    assert_equal(EVERY_PLUGIN_EXAMPLE, listed_names(minitest_project(PROJECT), patterns))
  end

  def test_the_spec_files_that_rspec_loaded_include_one_that_defines_no_example
    context = "RSpec.shared_context('with a rate') { let(:rate) { 2 } }\n"
    root = minitest_project(PROJECT.merge("spec/context_spec.rb": context))
    program = <<~RUBY
      module PokaYokeMutation
        runner = ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd)
        runner.load_poka_yokes
        puts(runner.loaded_files.map { |path| File.basename(path) }.sort)
      end
    RUBY

    assert_equal(%w[a_spec.rb context_spec.rb], run_in(root, program).first.lines(chomp: true))
  end

  def test_a_pattern_that_matches_a_folder_raises_a_load_error_that_names_it
    program = <<~RUBY
      begin
        module PokaYokeMutation; ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd, files: ["plugins/*/spec"]).load_poka_yokes; end
      rescue LoadError => error
        puts(error.message)
      end
    RUBY
    root = minitest_project(PROJECT)
    output = run_in(root, program).first

    assert_equal("cannot load such file -- #{File.join(File.realpath(root), 'plugins', 'cart', 'spec')}\n", output)
  end
end
