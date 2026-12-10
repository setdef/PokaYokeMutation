# frozen_string_literal: true

require_relative("support/child_run")
require_relative("support/example_bundle")
require_relative("support/folder_removal")
require_relative("support/projects_ruby")
require_relative("test_helper")
require "fileutils"

# Whether an example's processes get the gems of its Gemfile from the bundle
# in the test's folder, whatever Bundler settings the computer has. If
# Bundler read any of the settings here, it would install Minitest elsewhere
# or leave it out: one in the example's `.bundle/config`, one in the user's,
# and the BUNDLE_ variables that the example's processes would inherit. The
# processes also inherit the suite's RUBYLIB, which holds a Minitest, so the
# test checks which Minitest Bundler set up, and not which one loads.
class ExampleBundleTest < Minitest::Test
  GEMFILE = "source \"https://rubygems.org\"\ngem \"minitest\"\n"
  ELSEWHERE = "BUNDLE_PATH: \"elsewhere\"\n"
  NO_GEMS = "BUNDLE_WITHOUT: \"default\"\n"
  # What a process of the example prints: the real path of the folder of the
  # Minitest that Bundler set up, or nothing.
  REPORT = 'spec = Gem.loaded_specs["minitest"]; print(spec && File.realpath(spec.full_gem_path))'
  private_constant(:GEMFILE, :ELSEWHERE, :NO_GEMS, :REPORT)

  def test_the_example_gets_the_gems_of_its_gemfile_from_its_bundle_whatever_settings_the_computer_has
    FolderRemoval.temporary("pym-example-bundle-") do |root|
      inherited = settings(root)
      FolderRemoval.temporary("pym-example-bundle-folder-") do |folder|
        out, err, status = report(root, folder, inherited)

        assert_equal(0, status.exitstatus, err)
        assert(out.start_with?(File.realpath(folder)), "Bundler set up the Minitest in #{out.inspect}.")
      end
    end
  end

  # Writes the example's Gemfile, its `.bundle/config`, and a user's, and
  # gives the variables that the example's processes inherit: that user's
  # home, and the BUNDLE_ variables of a computer whose bundle is elsewhere.
  private def settings(root)
    home = File.join(root, "home")
    write(File.join(root, "Gemfile"), GEMFILE)
    write(File.join(root, ".bundle", "config"), ELSEWHERE)
    write(File.join(home, ".bundle", "config"), NO_GEMS)
    { HOME: home, BUNDLE_PATH: File.join(root, "elsewhere"), BUNDLE_WITHOUT: "default" }.transform_keys(&:to_s)
  end

  private def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  # What a process of the example prints, with the example's bundle
  # installed into +folder+, on a computer whose processes inherit
  # +inherited+.
  private def report(root, folder, inherited)
    bundle = ExampleBundle.new(folder, ENV.to_h.merge(inherited))
    bundle.install(root)
    command = ProjectsRuby.gems.bundle_command("exec", ProjectsRuby.gems.ruby, "-e", REPORT)
    ChildRun.capture3_in(root, inherited.merge(bundle.environment), command)
  end
end
