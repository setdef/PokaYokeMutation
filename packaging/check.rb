# frozen_string_literal: true

# Checks the platform gem that gem.rb packed, installed with the Ruby that runs
# this script, as a user's shell runs it. Its executable prints the version, and
# verifies the poka-yokes of two copies of the sample project: one with no
# Gemfile, and one whose Gemfile lists pym, with `bundle exec`. The processes of
# both projects have to run on that Ruby, which the gem's launcher hands the app
# as the project's Ruby. The sample project's configuration is a KDL file, so
# each verification loads ferro-kdl, and the command line loads ferro-usage_lib.
# Its scope includes an ERB template, so each verification loads Herb, which the
# app has on every platform but Windows, where pym has to refuse the template
# instead. Run it in the repository's folder, outside any bundle, on the Ruby to
# run the project's tests with, as `ruby packaging/check.rb`.
require "fileutils"
require "tmpdir"
require_relative "check/installed_gem"
require_relative "check/sample_copy"

root = File.expand_path("..", __dir__)
packed = Dir[File.join(root, "tmp", "app", "gem", "pym-*.gem")].first || abort("gem.rb has packed no gem")
version = File.read(File.join(root, "lib", "pym", "version.rb"))[/VERSION = "(.+)"/, 1]
home = Dir.mktmpdir("pym-gem-home")
at_exit { FileUtils.remove_entry(home, true) }
installed = InstalledGem.new(home, version)
installed.install(packed)
installed.print_version
%i[verify verify_in_bundle].each do |way|
  Dir.mktmpdir("pym-app") do |project|
    SampleCopy.lay_down(root, project)
    installed.public_send(way, project)
    SampleCopy.judge(project)
  end
end
