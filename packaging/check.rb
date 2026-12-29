# frozen_string_literal: true

# Checks the platform gem that build.rb built, installed with the Ruby that runs
# this script, which has to be of the gem's platform, as a user's shell runs it. Its executable prints the version, and
# verifies the poka-yokes of four copies of the sample project: one with no
# Gemfile, one whose Gemfile lists pym, with `bundle exec`, one whose Ruby is
# another than the one that installed the gem, and one of that other Ruby inside
# `bundle exec` in another folder, with the PATH changed there. The processes of each project have
# to run on the Ruby that comes first on the PATH, and not on the app's. The
# sample project's configuration is a KDL file, so each verification loads
# ferro-kdl, and the command line loads ferro-usage_lib. Its scope includes an
# ERB template, so each verification loads Herb, which the app has on every
# platform but Windows, where pym has to refuse the template instead. Run it in
# the repository's folder, outside any bundle, with the folder of another Ruby's
# programs, as `ruby packaging/check.rb FOLDER`.
require "fileutils"
require "rubygems/package"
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
# gem install puts a gem for another platform in place too, and its command then
# can't find it, so the check names the cause before it installs.
spec = Gem::Package.new(packed).spec
unless Gem::Platform.match_spec?(spec)
  abort(
    "The Ruby that runs the check is for #{Gem::Platform.local}, and the gem is for #{spec.platform}, " \
      "whose command that Ruby can't run. Run the check with a Ruby for #{spec.platform}."
  )
end
home = Dir.mktmpdir("pym-gem-home")
at_exit { FileUtils.remove_entry(home, true) }
installed = InstalledGem.new(home, version)
installed.install(packed)
installed.print_version
ways = [
  [:verify, RbConfig.ruby],
  [:verify_in_bundle, RbConfig.ruby],
  [:verify, other],
  [:verify_inside_another_bundle, other],
]
ways.each do |way, ruby|
  Dir.mktmpdir("pym-app") do |project|
    SampleCopy.lay_down(root, project)
    installed.public_send(way, project, ruby)
    SampleCopy.judge(project)
  end
end
