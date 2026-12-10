# frozen_string_literal: true

require_relative("support/gem_home")
require_relative("support/heartbeat")
require_relative("support/local_bundle")
require_relative("support/projects_ruby")
require_relative("support/run_progress")
require_relative("test_helper")
require "tmpdir"

# What a process that `bundle exec` starts in a LocalBundle has of the test
# that watches the run: the heartbeat (see Heartbeat), which a bundle that
# loads Poka-Yoke Mutation and starts its processes slowly on a busy computer
# would otherwise show as a run that made nothing.
class LocalBundleTest < Minitest::Test
  parallelize_me!

  PROGRAM = "print(ENV.fetch('RUBYOPT').include?('-r#{Heartbeat::NAME}'), ENV.key?('#{Heartbeat::FOLDER}'))".freeze
  private_constant(:PROGRAM)

  def test_a_process_of_bundle_exec_has_the_heartbeat
    Dir.mktmpdir("pym-local-bundle-") do |root|
      File.write(File.join(root, "Gemfile"), "source \"https://rubygems.org\"\n")
      bundle = LocalBundle.new(root, File.join(root, "gems"))
      lock = bundle.bundle("lock", "--local")
      GemHome.run(bundle.environment(frozen: false), lock, chdir: root, progress: RunProgress.new([root]))
      # The projects' Ruby by its path: the `ruby` on the PATH can be the
      # suite's, whose RubyGems then looks for the Bundler that the projects'
      # Ruby locked with among its own gems.
      status, out, err = bundle.exec(ProjectsRuby.gems.ruby, "-e", PROGRAM)

      assert_equal([0, "truetrue", ""], [status, out, err])
    end
  end
end
