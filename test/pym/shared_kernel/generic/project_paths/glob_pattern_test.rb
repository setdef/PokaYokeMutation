# frozen_string_literal: true

require_relative("../../../../test_helper")
require "fileutils"
require "pym/shared_kernel/generic/project_paths/glob_pattern"
require "tmpdir"

module PokaYokeMutation
  # Checks how a pattern splits into what `Dir.glob` reads as written and what
  # StrykerJS reads as every file below a folder.
  class GlobPatternTest < Minitest::Test
    parallelize_me!

    def test_a_pattern_with_no_two_stars_at_its_end_is_listed_as_written_and_names_no_folder
      glob = SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/**/*.rb")

      assert_equal([["lib/**/*.rb"], []], [glob.as_written, glob.below_folders])
    end

    def test_a_pattern_that_ends_in_two_stars_names_every_name_below_its_folder
      glob = SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/generated/**")

      assert_equal([[], ["lib/generated/**/*"]], [glob.as_written, glob.below_folders])
    end

    def test_a_pattern_of_two_stars_alone_names_every_name_below_the_root
      assert_equal(["**/*"], SharedKernel::Generic::ProjectPaths::GlobPattern.new("**").below_folders)
    end

    def test_two_stars_that_end_a_name_are_no_segment_of_their_own
      assert_equal([["lib/a**"], []], [SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/a**").as_written, SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/a**").below_folders])
    end

    def test_three_stars_at_the_end_read_as_written
      assert_equal([["lib/***"], []], [SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/***").as_written, SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/***").below_folders])
    end

    def test_an_escaped_star_before_the_last_star_reads_as_written
      assert_equal(["lib/\\**"], SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/\\**").as_written)
    end

    def test_each_alternative_that_ends_in_two_stars_names_what_is_below_its_folder
      assert_equal(["lib/**/*", "app/**/*"], SharedKernel::Generic::ProjectPaths::GlobPattern.new("{lib,app}/**").below_folders)
    end

    def test_an_alternative_that_does_not_end_in_two_stars_is_listed_as_written_beside_one_that_does
      glob = SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/{generated/**,shop.rb}")

      assert_equal([["lib/shop.rb"], ["lib/generated/**/*"]], [glob.as_written, glob.below_folders])
    end

    def test_a_pattern_keeps_its_encoding_whatever_its_alternatives
      glob = SharedKernel::Generic::ProjectPaths::GlobPattern.new("{café,x}/**")

      assert_equal([Encoding::UTF_8, "café/**/*"], [glob.below_folders.first.encoding, glob.below_folders.first])
    end

    def test_a_pattern_with_a_letter_outside_ascii_is_read_with_no_warning_from_ruby
      assert_silent { SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/café/**").below_folders }
    end

    def test_a_pattern_tagged_utf8_with_bytes_that_are_not_utf8_keeps_its_bytes
      glob = SharedKernel::Generic::ProjectPaths::GlobPattern.new("caf\xE9/**")

      assert_equal(["caf\xE9/**/*"], glob.below_folders)
    end

    def test_a_pattern_of_bytes_that_are_not_utf8_keeps_its_bytes
      assert_equal(["caf\xE9/**/*".b], SharedKernel::Generic::ProjectPaths::GlobPattern.new("caf\xE9/**".b).below_folders.map(&:b))
    end

    def test_the_names_listed_for_a_pattern_that_ends_in_two_stars_are_the_files_below_the_folder_and_no_folder
      files = %w[lib/a.rb lib/deep/b.rb lib/deep/.c.rb]
      listed = in_folder(files) { |folder| SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/**").listed(folder) }

      assert_equal(%w[lib/a.rb lib/deep/b.rb], listed.sort)
    end

    def test_the_names_listed_for_a_pattern_that_does_not_end_in_two_stars_are_all_that_dir_glob_lists
      listed = in_folder(%w[lib/a.rb lib/deep/b.rb]) { |folder| SharedKernel::Generic::ProjectPaths::GlobPattern.new("lib/*").listed(folder) }

      assert_equal(%w[lib/a.rb lib/deep], listed.sort)
    end

    def test_the_names_listed_for_a_group_hold_those_of_each_alternative
      files = %w[lib/a.rb lib/deep/b.rb app/c.rb]
      listed = in_folder(files) { |folder| SharedKernel::Generic::ProjectPaths::GlobPattern.new("{lib/**,app/*.rb}").listed(folder) }

      assert_equal(%w[app/c.rb lib/a.rb lib/deep/b.rb], listed.sort)
    end

    def in_folder(names)
      Dir.mktmpdir("pym-glob-pattern-") do |folder|
        names.each do |name|
          FileUtils.mkdir_p(File.dirname(File.join(folder, name)))
          File.write(File.join(folder, name), "")
        end
        yield(folder)
      end
    end
  end
end
