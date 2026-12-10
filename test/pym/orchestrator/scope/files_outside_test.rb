# frozen_string_literal: true

require_relative("../../../support/scope_files_project")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks that `pym` refuses a file outside the project's root that a pattern
  # of `scope` matches, by an alternative in braces, by a symbolic link, or by
  # an absolute path. The project is a folder inside a folder that also holds
  # the files outside it.
  class ScopeFilesOutsideTest < Minitest::Test
    parallelize_me!

    include ScopeFilesProject

    def setup
      super
      @root = File.join(@parent, "project")
      @outside = File.join(@parent, "outside")
      write("project/lib/a.rb")
      write("project/other/b.rb")
      write("outside/o.rb")
      write("outside/deep/d.rb")
    end

    def test_an_alternative_in_braces_that_goes_above_the_root_matches_a_file_that_is_refused_as_outside_it
      message = refusal("{../outside,lib}/*.rb")

      assert_includes(message, %("../outside/o.rb"))
      assert_includes(message, "outside the project's root")
    end

    def test_an_absolute_alternative_in_braces_outside_the_root_matches_a_file_that_is_refused_as_outside_it
      assert_includes(refusal("{#{@outside},lib}/*.rb"), "outside the project's root")
    end

    def test_a_symbolic_link_inside_the_root_to_a_file_outside_it_is_refused_as_outside_the_root
      File.symlink(File.join(@outside, "o.rb"), File.join(@root, "lib", "link.rb"))
      message = refusal("lib/*.rb")

      assert_includes(message, %("lib/link.rb"))
      assert_includes(message, File.realpath(File.join(@outside, "o.rb")))
    end

    def test_a_symbolic_link_inside_the_root_to_a_folder_outside_it_is_refused_as_outside_the_root
      File.symlink(@outside, File.join(@root, "lib", "linked"))

      assert_includes(refusal("lib/linked/*.rb"), %("lib/linked/o.rb"))
    end

    def test_a_symbolic_link_to_a_file_inside_the_root_is_a_file_inside_it
      File.symlink(File.join(@root, "other", "b.rb"), File.join(@root, "lib", "link.rb"))

      assert_equal(%w[lib/a.rb lib/link.rb], selected("lib/*.rb"))
    end

    def test_a_symbolic_link_to_a_folder_inside_the_root_is_a_folder_inside_it
      File.symlink(File.join(@root, "other"), File.join(@root, "lib", "linked"))

      assert_equal(%w[lib/linked/b.rb], selected("lib/linked/*.rb"))
    end

    def test_a_file_outside_the_root_that_a_later_pattern_leaves_out_is_not_selected
      File.symlink(File.join(@outside, "o.rb"), File.join(@root, "lib", "link.rb"))

      assert_equal(%w[lib/a.rb], selected("lib/*.rb", "!lib/link.rb"))
    end

    def test_a_root_that_is_itself_reached_through_a_symbolic_link_holds_its_files
      through = File.join(@parent, "through")
      File.symlink(@root, through)

      assert_equal(%w[lib/a.rb], Orchestrator::Scope::Files.new(through, ["lib/*.rb"]).to_a)
    end
  end
end
