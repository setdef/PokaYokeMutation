# frozen_string_literal: true

# Checks the platform gem that gem.rb packed: installed with the Ruby that
# runs this script, its executable prints the version and runs the sample
# project, whose processes have to run on that Ruby, which the gem's
# launcher hands the app as the project's Ruby. The sample project's
# configuration is a KDL file, so the run loads ferro-kdl, and the command
# line loads ferro-usage_lib. Run it in the repository's
# folder, outside any bundle, on the Ruby to run the project's tests with, as
# `ruby packaging/check.rb`.
require "English"
require "fileutils"
require "json"
require "rbconfig"
require "tmpdir"

root = File.expand_path("..", __dir__)
packed = Dir[File.join(root, "tmp", "app", "gem", "pym-*.gem")].first || abort("gem.rb has packed no gem")
version = File.read(File.join(root, "lib", "pym", "version.rb"))[/VERSION = "(.+)"/, 1]
home = Dir.mktmpdir("pym-gem-home")
at_exit { FileUtils.remove_entry(home, true) }
install = ["install", "--local", "--no-document", "--install-dir", home, packed]
system(RbConfig.ruby, "-S", "gem", *install, exception: true)
# RubyGems' script for the executable, as a user's shell runs it, with the
# installed gem where RubyGems looks first.
program = [RbConfig.ruby, File.join(home, "bin", "pym")]
# The run unsets the variables that name the project's Ruby in every
# process that it starts, so the project's test reads this one.
environment = { GEM_HOME: home, CHECKED_RUBY: RbConfig.ruby }.transform_keys(&:to_s)

printed = IO.popen(environment, [*program, "--version"], &:read)
unless $CHILD_STATUS.success? && printed.chomp == version
  abort("pym --version printed #{printed.inspect}, not #{version}")
end

Dir.mktmpdir("pym-app") do |project|
  FileUtils.cp_r(File.join(root, "test", "fixtures", "sample_project", "."), project)
  # A KDL file, which the app reads with ferro-kdl.
  FileUtils.mkdir_p(File.join(project, ".config", "pym"))
  File.write(File.join(project, ".config", "pym", "config.kdl"), <<~KDL)
    scope "lib/**/*.rb"
    test-runner "minitest"
    reporters "json"
  KDL
  File.write(File.join(project, "test", "ruby_test.rb"), <<~RUBY)
    require "rbconfig"
    require "test_helper"

    class RubyTest < Minitest::Test
      def test_runs_on_the_ruby_that_runs_the_check
        assert_equal(ENV.fetch("CHECKED_RUBY"), RbConfig.ruby)
      end
    end
  RUBY
  # Enough to parse that the instrumenter parses the file's plain mutants in
  # a pool of parse workers, which run on the app's Ruby.
  methods = (1..600).map { |number| "  def self.at#{number}(a, b) = ((a + #{number}) * b) - (a / 2) > #{number}\n" }
  File.write(File.join(project, "lib", "table.rb"), "module Table\n#{methods.join}end\n")
  system(environment, *program, "verify", chdir: project, exception: true)
  report = JSON.parse(File.read(File.join(project, "reports", "mutation", "mutation.json")))
  statuses = report["files"].values.flat_map { |file| file["mutants"].map { |red_rabbit| red_rabbit["status"] } }
  abort("the run killed no mutant: #{statuses.tally}") unless statuses.include?("Killed")
  puts(statuses.tally)
end
