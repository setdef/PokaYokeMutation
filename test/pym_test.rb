# frozen_string_literal: true

require_relative("test_helper")

# Checks the version that the gem reports, and that it ships no code that only
# its tests use.
class PokaYokeMutationTest < Minitest::Test
  parallelize_me!

  def test_version_is_one_that_rubygems_accepts
    assert(Gem::Version.correct?(PokaYokeMutation::VERSION))
  end

  def test_version_matches_the_version_in_the_gemspec
    gemspec = Gem::Specification.load(File.expand_path("../pym.gemspec", __dir__))

    assert_equal(PokaYokeMutation::VERSION, gemspec.version.to_s)
  end

  def test_the_description_says_more_than_the_summary
    gemspec = Gem::Specification.load(File.expand_path("../pym.gemspec", __dir__))

    # The gem that Fledge writes takes its description from the app's fledge.kdl.
    app = File.read(File.expand_path("../packaging/app/fledge.kdl", __dir__), encoding: Encoding::UTF_8)

    assert_operator(app[/^long-description """\n(.+?)\n *"""/m, 1].length, :>, gemspec.summary.length)
  end

  def test_the_gem_links_its_repository_and_the_forum
    gemspec = Gem::Specification.load(File.expand_path("../pym.gemspec", __dir__))
    repository = "https://github.com/setdef/PokaYokeMutation"

    assert_equal(
      [repository, repository, "https://forum.setdef.com/c/pym/16", "#{repository}/blob/trunk/CHANGELOG.md"],
      [gemspec.homepage, *gemspec.metadata.values_at("source_code_uri", "bug_tracker_uri", "changelog_uri")]
    )
  end

  def test_the_gem_ships_no_contract_tests
    gemspec = Gem::Specification.load(File.expand_path("../pym.gemspec", __dir__))

    assert_empty(gemspec.files.grep(%r{\Alib/pym/testing}))
  end
end
