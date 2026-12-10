# frozen_string_literal: true

require_relative("../../test_helper")
require "fileutils"
require "pym/project_process/bundle"
require "pym/project_process/bundle_setup_error"
require "tmpdir"

module PokaYokeMutation
  # Checks when a project process loads Bundler's setup: for a Gemfile that
  # Bundler would find from the process's folder, and for none otherwise, and
  # what it gives when the setup raises.
  class ProjectProcessBundleTest < Minitest::Test
    parallelize_me!

    # A stand-in for Kernel that notes each library it is asked to load.
    class Loader
      attr_reader :loaded

      def initialize
        @loaded = []
      end

      def require(name)
        @loaded.push(name)
      end
    end

    # A stand-in for Kernel whose every library raises +error+.
    class FailingLoader
      def initialize(error)
        @error = error
      end

      def require(_name)
        raise(@error)
      end
    end

    def bundle_after(loader)
      Dir.mktmpdir do |folder|
        File.write(File.join(folder, "Gemfile"), "")
        return ProjectProcess::Bundle.set_up({}, folder, loader)
      end
    end

    def set_up_in(folder, gemfile = nil)
      loader = Loader.new
      environment = gemfile ? { BUNDLE_GEMFILE: gemfile }.transform_keys(&:to_s) : {}
      ProjectProcess::Bundle.set_up(environment, folder, loader)
      loader.loaded
    end

    def test_a_folder_with_a_gemfile_loads_the_setup
      Dir.mktmpdir do |folder|
        File.write(File.join(folder, "Gemfile"), "")

        assert_equal(["bundler/setup"], set_up_in(folder))
      end
    end

    def test_a_folder_with_a_gems_rb_loads_the_setup
      Dir.mktmpdir do |folder|
        File.write(File.join(folder, "gems.rb"), "")

        assert_equal(["bundler/setup"], set_up_in(folder))
      end
    end

    def test_a_folder_below_a_gemfile_loads_the_setup
      Dir.mktmpdir do |folder|
        File.write(File.join(folder, "Gemfile"), "")
        below = File.join(folder, "lib", "deeper")
        FileUtils.mkdir_p(below)

        assert_equal(["bundler/setup"], set_up_in(below))
      end
    end

    def test_a_folder_with_a_gemfile_that_is_a_folder_loads_nothing
      Dir.mktmpdir do |folder|
        FileUtils.mkdir(File.join(folder, "Gemfile"))

        assert_empty(set_up_in(folder))
      end
    end

    def test_no_gemfile_anywhere_loads_nothing
      Dir.mktmpdir { |folder| assert_empty(set_up_in(folder)) }
    end

    def test_a_gemfile_named_by_the_environment_loads_the_setup_wherever_it_is
      Dir.mktmpdir { |folder| assert_equal(["bundler/setup"], set_up_in(folder, "/no/such/Gemfile")) }
    end

    def test_an_empty_gemfile_variable_names_none
      Dir.mktmpdir { |folder| assert_empty(set_up_in(folder, "")) }
    end

    def test_a_setup_that_works_gives_nothing
      assert_nil(bundle_after(Loader.new))
    end

    def test_no_gemfile_gives_nothing
      Dir.mktmpdir { |folder| assert_nil(ProjectProcess::Bundle.set_up({}, folder, Loader.new)) }
    end

    def test_a_setup_that_raises_gives_the_class_and_message_of_what_it_raised
      raised = [RuntimeError.new("no gem"), SystemExit.new(7, "exit"), LoadError.new("no file"), SyntaxError.new("a")]
      raised.each do |each_raised|
        error = bundle_after(FailingLoader.new(each_raised))

        assert_instance_of(ProjectProcess::BundleSetupError, error)
        assert_equal("#{each_raised.class}: #{each_raised.message}", error.message)
      end
    end

    def test_an_interrupt_during_the_setup_goes_through
      assert_raises(Interrupt) { bundle_after(FailingLoader.new(Interrupt.new)) }
    end
  end
end
