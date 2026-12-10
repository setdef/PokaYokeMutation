# frozen_string_literal: true

require_relative("../../../support/rspec_project")
require_relative("../../../support/settings_root")
require_relative("../../../support/short_folder_name")

module PokaYokeMutation
  # How the RSpec adapter lists a project's examples and names them, and which
  # of RSpec's options it leaves out, with small projects loaded into this
  # process. Each project's groups have descriptions of their own, because
  # every group stays defined here.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class RSpecListingTest < Minitest::Test
    include RSpecProject

    ORDERED = { "spec/ordered_spec.rb": <<~RUBY }.freeze
      RSpec.describe "Ordered" do
        it("first") { nil }
        describe("inside") { it("second") { nil } }
        it("third") { nil }
      end
    RUBY
    NAMED = { "spec/shop/named_spec.rb": "RSpec.describe('Named') { it('works') { nil } }\n" }.freeze
    WRITTEN = { "spec/written_spec.rb": "RSpec.describe('Written') { it('passes') { nil } }\n" }.freeze
    DRY = { "spec/dry_spec.rb": <<~RUBY }.freeze
      RSpec.describe("Dry") { it("runs") { (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:dry) } }
    RUBY
    private_constant(:DRY, :NAMED, :ORDERED, :WRITTEN)

    def test_a_groups_own_examples_come_before_those_of_the_groups_inside_it
      names = loaded(ORDERED).load_poka_yokes.map(&:name).grep(/\AOrdered /)

      assert_equal(["Ordered first", "Ordered third", "Ordered inside second"], names)
    end

    def test_each_poka_yoke_has_its_examples_id_and_full_description_and_its_file_from_the_root
      root = minitest_project(NAMED)
      spec = File.join(root, "spec")
      poka_yoke = ProjectProcess::TestRunners::RSpecRunner.new(root, args: [spec]).load_poka_yokes.find { |each| each.name == "Named works" }
      expected = SharedKernel::Verification::PokaYoke.new(
        id: "#{File.join(spec, 'shop', 'named_spec.rb')}[1:1]",
        name: "Named works",
        file: "spec/shop/named_spec.rb",
        location: nil
      )

      assert_equal(expected, poka_yoke)
    end

    def test_a_file_is_listed_by_its_path_from_a_root_that_a_command_takes_in_a_short_named_folder
      project = minitest_project(NAMED)
      root = SettingsRoot.from(ShortFolderName.of(project))
      spec = File.join(File.realpath(project), "spec")
      runner = ProjectProcess::TestRunners::RSpecRunner.new(root, args: [spec])

      assert_equal(["spec/shop/named_spec.rb"], runner.load_poka_yokes.map(&:file))
    end

    def test_a_formatter_that_the_arguments_name_writes_no_file
      root = minitest_project(WRITTEN)
      out = File.join(root, "rspec.txt")
      runner = ProjectProcess::TestRunners::RSpecRunner.new(
        root,
        args: ["--format", "progress", "--out", out, File.join(root, "spec")]
      )
      run_named(runner, "Written passes")

      refute_path_exists(out)
    end

    def test_a_dry_run_that_the_arguments_ask_for_still_runs_each_examples_code
      root = minitest_project(DRY)
      runner = ProjectProcess::TestRunners::RSpecRunner.new(root, args: ["--dry-run", File.join(root, "spec")])
      Testing::SampleRuns.take
      run_named(runner, "Dry runs")

      assert_equal([:dry], Testing::SampleRuns.take)
    end
  end
end
