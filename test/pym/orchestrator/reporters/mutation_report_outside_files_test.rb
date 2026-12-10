# frozen_string_literal: true

require_relative("../../../support/report_building")
require_relative("../../../support/rspec_project")
require "fileutils"
require "tmpdir"

module PokaYokeMutation
  # The project is a folder inside a folder that also holds the file outside it.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MutationReportOutsideFilesTest < Minitest::Test
    include ReportBuilding
    include RSpecProject

    SECRET = "a line that is not the project's\n"
    private_constant(:SECRET)

    def setup
      @parent = Dir.mktmpdir("pym-outside-files-")
      @root = File.join(@parent, "project")
      FileUtils.mkdir_p(File.join(@root, "test"))
      File.binwrite(File.join(@root, "test", "inside_test.rb"), "class InsideTest; end\n")
      @outside = File.join(@parent, "outside_test.rb")
      File.binwrite(@outside, SECRET)
    end

    def teardown
      super
      FileUtils.remove_entry(@parent)
    end

    def report_files_of(*files)
      poka_yokes = files.each_with_index.map do |file, index|
        SharedKernel::Verification::PokaYoke.new(id: "T#{index}", name: "test_#{index}", file:, location: nil)
      end
      JSON.parse(JSON.generate(build(@root, [], poka_yokes:).to_h), symbolize_names: true)[:testFiles]
    end

    def test_a_poka_yoke_in_a_file_inside_the_root_has_the_files_source
      files = report_files_of("test/inside_test.rb")

      assert_equal([:"test/inside_test.rb"], files.keys)
      assert_equal("class InsideTest; end\n", files[:"test/inside_test.rb"][:source])
    end

    def test_a_poka_yoke_in_a_file_that_a_path_with_dots_leads_outside_the_root_to_has_no_source
      files = report_files_of("../outside_test.rb")

      assert_equal({ "": { tests: [{ id: "T0", name: "test_0" }] } }, files)
    end

    def test_a_poka_yoke_in_a_file_that_an_absolute_path_names_outside_the_root_has_no_source
      files = report_files_of(@outside)

      assert_equal({ "": { tests: [{ id: "T0", name: "test_0" }] } }, files)
    end

    def test_a_poka_yoke_in_a_file_that_a_link_inside_the_root_leads_outside_it_to_has_no_source
      File.symlink(@outside, File.join(@root, "test", "link_test.rb"))
      files = report_files_of("test/link_test.rb")

      assert_equal({ "": { tests: [{ id: "T0", name: "test_0" }] } }, files)
    end

    # Minitest names the file of a test that class_eval of a string defines
    # like this.
    def test_a_poka_yoke_in_a_file_that_does_not_exist_has_no_source
      files = report_files_of("(eval at #{File.join(@root, 'catalog.rb')}:69)", "test/gone_test.rb")

      assert_equal({ "": { tests: [{ id: "T0", name: "test_0" }, { id: "T1", name: "test_1" }] } }, files)
    end

    def test_a_poka_yoke_in_an_absolute_path_inside_the_root_has_the_files_source
      files = report_files_of(File.join(@root, "test", "inside_test.rb"))

      assert_equal("class InsideTest; end\n", files.values.first[:source])
    end

    def test_the_poka_yokes_of_files_outside_the_root_are_listed_with_the_poka_yokes_that_have_no_file
      files = report_files_of("test/inside_test.rb", @outside, nil, "../outside_test.rb")

      assert_equal(
        [[:"test/inside_test.rb", %w[T0]], [:"", %w[T1 T2 T3]]],
        files.map { |name, entry| [name, entry[:tests].map { |poka_yoke| poka_yoke[:id] }] }
      )
    end

    def test_no_file_outside_the_root_has_its_text_in_the_report
      files = report_files_of(@outside, "../outside_test.rb")

      refute_includes(JSON.generate(files), "not the project's")
    end

    # Every group stays defined in this process, so each test gives its own `tag`.
    def gem_example(tag)
      gem = File.join(@parent, "gem", "shared_examples.rb")
      FileUtils.mkdir_p(File.dirname(gem))
      File.binwrite(gem, %(RSpec.shared_examples("#{tag} examples") { it("is checked") { nil } }\n))
      spec = "load #{gem.inspect}\nRSpec.describe('#{tag}') { include_examples('#{tag} examples') }\n"
      root = minitest_project("spec/#{tag}_spec.rb": spec)
      runner = ProjectProcess::TestRunners::RSpecRunner.new(root, args: [File.join(root, "spec")])
      [root, runner.load_poka_yokes.find { |each| each.name == "#{tag} is checked" }, gem]
    end

    # RSpec reports the file that defines a shared example, so an example that a
    # gem defines has a file in the gem.
    def test_an_example_that_a_gem_defines_has_a_file_in_the_gem
      _, poka_yoke, gem = gem_example("Gem file")

      assert_equal(File.realpath(gem), File.realpath(poka_yoke.file))
    end

    def test_an_example_that_a_gem_defines_has_no_source_in_the_report
      root, poka_yoke, = gem_example("Gem report")
      document = JSON.parse(JSON.generate(build(root, [], poka_yokes: [poka_yoke]).to_h), symbolize_names: true)

      assert_equal({ "": { tests: [{ id: poka_yoke.id, name: "Gem report is checked" }] } }, document[:testFiles])
    end
  end
end
