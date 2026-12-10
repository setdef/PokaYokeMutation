# frozen_string_literal: true

require_relative("../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../support/runtime_process")
require "pym/launcher/ruby_fiddle"
require "tmpdir"

module PokaYokeMutation
  # Where the Fiddle that Ruby installs with itself is, which a process inside
  # a bundle that holds no Fiddle can still load.
  class RubyFiddleTest < Minitest::Test
    parallelize_me!

    include RuntimeProcess

    def specification(folder, version, name: "fiddle")
      spec = Gem::Specification.new do |fiddle|
        fiddle.name = name
        fiddle.version = version
        fiddle.require_paths = ["lib"]
      end
      path = File.join(folder, "specifications", "#{name}-#{version}.gemspec")
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, spec.to_ruby)
    end

    # In a process of its own, which has loaded no Fiddle, `Launcher::RubyFiddle.load`
    # from a folder whose `fiddle.rb` raises, and then from one whose
    # `fiddle.rb` warns, with `$VERBOSE` false, as it is when Ruby runs with no
    # option that sets it. It prints the error, and `$VERBOSE` after each load.
    STAND_IN_LOADS = <<~RUBY
      require "pym/launcher/ruby_fiddle"
      module PokaYokeMutation
        $VERBOSE = false
        error = begin
          Launcher::RubyFiddle.load([ENV.fetch("RAISING")])
        rescue LoadError => raised
          raised.message
        end
        after_raise = $VERBOSE
        Launcher::RubyFiddle.load([ENV.fetch("WARNING")])
        p([error, after_raise, $VERBOSE])
      end
    RUBY
    private_constant(:STAND_IN_LOADS)

    # What STAND_IN_LOADS printed, and what it wrote to standard error.
    def stand_in_loads
      Dir.mktmpdir("pym-fiddle-") do |parent|
        sources = { RAISING: %(raise(LoadError, "unloadable")\n), WARNING: %(warn("loaded")\n) }
        folders = sources.to_h do |name, source|
          folder = File.join(parent, name.to_s)
          FileUtils.mkdir_p(folder)
          File.write(File.join(folder, "fiddle.rb"), source)
          [name, folder]
        end
        run_program(STAND_IN_LOADS, { RUBYOPT: nil, BUNDLER_SETUP: nil, **folders })
      end
    end

    def test_the_newest_fiddle_among_the_gems_that_ruby_installed_gives_its_folders_alone
      Dir.mktmpdir("pym-gems-") do |folder|
        specification(folder, "1.1.8")
        specification(folder, "1.1.10")

        assert_equal([File.join(folder, "gems", "fiddle-1.1.10", "lib")], Launcher::RubyFiddle.require_paths(folder))
      end
    end

    def test_the_specifications_of_gems_with_other_names_count_for_nothing
      Dir.mktmpdir("pym-gems-") do |folder|
        specification(folder, "1.1.8")
        specification(folder, "9.0.0", name: "fiddler")
        specification(folder, "9.0.0", name: "other")

        assert_equal([File.join(folder, "gems", "fiddle-1.1.8", "lib")], Launcher::RubyFiddle.require_paths(folder))
      end
    end

    def test_a_gem_whose_name_only_starts_with_fiddle_dash_counts_for_nothing
      Dir.mktmpdir("pym-gems-") do |folder|
        specification(folder, "1.1.8")
        specification(folder, "9.0.0", name: "fiddle-ext")

        assert_equal([File.join(folder, "gems", "fiddle-1.1.8", "lib")], Launcher::RubyFiddle.require_paths(folder))
      end
    end

    def test_fiddle_loads_with_its_warnings_left_out_and_verbose_as_it_was_also_after_a_raise
      assert_equal([%(["unloadable", false, false]\n), []], stand_in_loads)
    end

    def test_a_gems_folder_whose_name_holds_a_glob_character_gives_its_fiddles_folders
      Dir.mktmpdir("pym-gems-") do |parent|
        folder = File.join(parent, "gems[1]")
        specification(folder, "1.1.8")

        assert_equal([File.join(folder, "gems", "fiddle-1.1.8", "lib")], Launcher::RubyFiddle.require_paths(folder))
      end
    end

    def test_a_ruby_whose_fiddle_is_a_default_gem_gives_no_folder
      Dir.mktmpdir("pym-gems-") do |folder|
        assert_empty(Launcher::RubyFiddle.require_paths(folder))
      end
    end

    def test_loading_fiddle_from_folders_already_on_the_load_path_adds_none
      before = $LOAD_PATH.dup
      Launcher::RubyFiddle.load(before.first(1))

      assert_equal([before, "constant"], [$LOAD_PATH, defined?(Fiddle::Function)])
    end
  end
end
