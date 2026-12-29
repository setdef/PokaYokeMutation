# frozen_string_literal: true

# Checks the platform gem that build.rb built, installed with the Ruby that runs
# this script, as a user's shell runs it. Its executable prints the version, and
# verifies the poka-yokes of three copies of the sample project: one with no
# Gemfile, one whose Gemfile lists pym, with `bundle exec`, and one whose Ruby is
# another than the one that installed the gem. The processes of each project have
# to run on the Ruby that comes first on the PATH, and not on the app's. The
# sample project's configuration is a KDL file, so each verification loads
# ferro-kdl, and the command line loads ferro-usage_lib. Its scope includes an
# ERB template, so each verification loads Herb, which the app has on every
# platform but Windows, where pym has to refuse the template instead. Run it in
# the repository's folder, outside any bundle, with the folder of another Ruby's
# programs, as `ruby packaging/check.rb FOLDER`.
require "fileutils"
require "tmpdir"
require_relative "check/installed_gem"
require_relative "check/sample_copy"

folder = ARGV.first || abort("usage: ruby packaging/check.rb FOLDER")
other = IO.popen([File.join(folder, "ruby"), "-e", "print(RbConfig.ruby)"], &:read)
abort("#{folder} has the Ruby that runs the check") if other == RbConfig.ruby
root = File.expand_path("..", __dir__)
version = File.read(File.join(root, "lib", "pym", "version.rb"))[/VERSION = "(.+)"/, 1]
built = File.join(root, "tmp", "app", "dist", "pym-#{Gem::Version.new(version)}")
packed = Dir["#{built}-*.gem"].first || abort("build.rb has built no gem for this platform")
abort("build.rb has built no gem for the other platforms") unless File.file?("#{built}.gem")
home = Dir.mktmpdir("pym-gem-home")
at_exit { FileUtils.remove_entry(home, true) }
installed = InstalledGem.new(home, version)
installed.install(packed)
installed.print_version
[[:verify, RbConfig.ruby], [:verify_in_bundle, RbConfig.ruby], [:verify, other]].each do |way, ruby|
  Dir.mktmpdir("pym-app") do |project|
    SampleCopy.lay_down(root, project)
    installed.public_send(way, project, ruby)
    SampleCopy.judge(project)
  end
end
