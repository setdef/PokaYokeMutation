# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/scope/files"

module PokaYokeMutation
  # Checks the files that a pattern matches when a file name holds bytes that
  # aren't valid UTF-8, as a name on Linux may. Only Linux can make such a file,
  # so Dir.glob stands in with the names it gives there: UTF-8 under a UTF-8
  # locale, and binary under the C locale.
  #
  # This class runs serially because its tests replace `Dir.glob`, `File.file?`, `File.open` and `File.realpath`, which
  # every thread shares.
  class ScopeFilesBytesTest < Minitest::Test
    BROKEN = "lib/caf\xE9.rb"
    GLOBBING = File::FNM_PATHNAME | File::FNM_EXTGLOB
    private_constant(:BROKEN, :GLOBBING)

    # The names that the pattern matches, as bytes, as Dir.glob matches them.
    def selected(root, names, *patterns)
      glob = lambda do |pattern, base:|
        assert_equal(File.absolute_path(root).b, base.b)
        matching = names.select { |name| File.fnmatch?(pattern.b, name.b, GLOBBING) }
        matching.map(&:dup)
      end
      stubbed(glob) { Orchestrator::Scope::Files.new(root, patterns).to_a }
    end

    # No folder or file exists, so each file is its own real path and opens.
    def stubbed(glob, &)
      real = -> (path, *) { path }
      Dir.stub(:glob, glob) { File.stub(:file?, true) { File.stub(:open, true) { File.stub(:realpath, real, &) } } }
    end

    def test_a_file_whose_name_is_not_utf8_is_selected_by_its_bytes_under_a_utf8_locale
      assert_equal([BROKEN.b, "lib/ok.rb"], selected("/app", [BROKEN, "lib/ok.rb"], "lib/*.rb").sort_by(&:b))
    end

    def test_a_file_whose_name_is_not_utf8_is_selected_by_its_bytes_under_the_c_locale
      assert_equal([BROKEN.b], selected("/app", [BROKEN.b], "lib/*.rb"))
    end

    def test_a_file_whose_name_is_not_utf8_is_matched_by_a_pattern_that_ends_in_two_stars
      assert_equal([BROKEN.b, "lib/ok.rb"], selected("/app", [BROKEN, "lib/ok.rb"], "lib/**").sort_by(&:b))
    end

    def test_a_file_whose_name_is_not_utf8_is_matched_by_a_pattern_of_bytes_that_ends_in_two_stars
      assert_equal([BROKEN.b], selected("/rööt", [BROKEN.b], "lib/**".b))
    end

    def test_a_pattern_that_leaves_out_by_two_stars_at_its_end_leaves_such_a_file_out
      assert_empty(selected("/app", [BROKEN, "lib/ok.rb"], "lib/*.rb", "!lib/**"))
    end

    def test_a_name_that_is_valid_utf8_stays_utf8_beside_one_that_is_not
      found = selected("/app", ["lib/café.rb", BROKEN], "lib/*.rb")

      expected = { "lib/café.rb".b => Encoding::UTF_8, BROKEN.b => Encoding::BINARY }

      assert_equal(expected, found.to_h { |name| [name.b, name.encoding] })
    end

    def test_a_file_whose_name_is_not_utf8_is_selected_under_a_root_with_a_letter_outside_ascii
      assert_equal([BROKEN.b], selected("/rööt", [BROKEN], "lib/*.rb"))
    end

    def test_a_pattern_that_leaves_out_by_a_wildcard_leaves_such_a_file_out
      assert_equal(["lib/ok.rb"], selected("/app", [BROKEN, "lib/ok.rb"], "lib/*.rb", "!lib/caf?.rb"))
    end

    def test_a_pattern_of_the_bytes_of_the_name_leaves_such_a_file_out
      assert_equal(["lib/ok.rb"], selected("/app", [BROKEN, "lib/ok.rb"], "lib/*.rb", "!#{BROKEN.b}".b))
    end

    def test_a_pattern_of_the_bytes_of_the_name_leaves_such_a_file_out_of_a_root_with_a_letter_outside_ascii
      assert_equal(["lib/ok.rb"], selected("/rööt", [BROKEN, "lib/ok.rb"], "lib/*.rb", "!#{BROKEN.b}".b))
    end

    # Dir.glob raises when the pattern and the base, each with a letter outside
    # ASCII, are in different encodings, so each pattern gets the root in its
    # own tag.
    def test_a_pattern_of_bytes_that_are_not_utf8_gets_a_base_with_its_tag_under_a_root_with_a_letter_outside_ascii
      given = []
      glob = -> (_pattern, base:) { (given << base) && [] }
      stubbed(glob) { Orchestrator::Scope::Files.new("/rööt", ["lib/caf\xE9.rb".b, "lib/café.rb", "lib/*.rb"]).to_a }

      assert_equal([Encoding::BINARY, Encoding::UTF_8, Encoding::UTF_8], given.map(&:encoding))
    end
  end
end
