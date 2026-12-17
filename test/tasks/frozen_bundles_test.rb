# frozen_string_literal: true

require_relative("../../tasks/frozen_bundles")
require_relative("../test_helper")

# Holds Bundler's undocumented check of a frozen install, which
# FrozenBundles calls (see tasks/frozen_bundles.rb), to what it must do: take a
# lockfile that matches its Gemfile, and refuse one that doesn't.
class FrozenBundlesTest < Minitest::Test
  parallelize_me!

  SOURCE = "source \"https://rubygems.org\"\n"
  HERB = "gem \"herb\", \"0.11.3\"\n"
  LOCKFILE = <<~LOCK
    GEM
      remote: https://rubygems.org/
      specs:

    PLATFORMS
      ruby

    DEPENDENCIES
  LOCK

  def test_a_lockfile_that_matches_its_gemfile_has_no_fault
    in_bundles(SOURCE) { |root| assert_empty(FrozenBundles.fault(root, "Gemfile")) }
  end

  def test_a_lockfile_that_lacks_a_gem_of_its_gemfile_has_a_fault
    in_bundles(SOURCE + HERB) do |root|
      assert_match(/frozen mode is set.*herb \(= 0\.11\.3\)/m, FrozenBundles.fault(root, "Gemfile"))
    end
  end

  def test_the_faults_of_every_bundle_are_those_of_its_gemfile
    in_bundles(SOURCE) do |root|
      File.write(File.join(root, "gemfiles/prism_1_7.gemfile"), SOURCE + HERB)

      assert_equal(["gemfiles/prism_1_7.gemfile"], FrozenBundles.faults(root).keys)
    end
  end

  # A process-wide swap of the environment, as Bundler.with_original_env does
  # for as long as its block runs, would start the processes of the tests that
  # run beside this one in the original environment.
  def test_a_check_leaves_the_environment_of_this_process_as_it_was
    in_bundles(SOURCE) do |root|
      before = ENV.values_at("BUNDLE_GEMFILE", "RUBYOPT")
      during = nil
      capture = -> (*) { [(during = ENV.values_at("BUNDLE_GEMFILE", "RUBYOPT")), Struct.new(:success?).new(true)] }
      FrozenBundles.fault(root, "Gemfile", capture)

      assert_equal(before, during)
    end
  end

  private def in_bundles(gemfile)
    Dir.mktmpdir do |root|
      FrozenBundles::GEMFILES.each do |path|
        FileUtils.mkdir_p(File.dirname(File.join(root, path)))
        File.write(File.join(root, path), gemfile)
        File.write(File.join(root, "#{path}.lock"), LOCKFILE)
      end
      yield(root)
    end
  end

  private_constant(:SOURCE, :HERB, :LOCKFILE)
end
