# frozen_string_literal: true

# Builds the orchestrator into a Fledge app for the platform of the computer
# it runs on, in tmp/app/dist. Run it in this folder, on the Ruby that
# ../mise.toml pins, as `bundle exec ruby build.rb`.
#
# Fledge puts the whole of a project's folder in the app, and the
# repository's folder holds the tests, the tools' bundle, and the docs, so
# the build copies the files that the gem holds into a folder of its own,
# with the files in app/ beside them: the program, and the Gemfile, the
# lockfile, and the cached gems of the app's bundle.
require "bundler"
require "fileutils"
require "fledge"
require "rbconfig"

root = File.expand_path("..", __dir__)
spec = Bundler.load_gemspec(File.join(root, "pym.gemspec"))
work = File.join(root, "tmp", "app")
project = File.join(work, "pym")
FileUtils.rm_rf(work)
spec.files.each do |file|
  FileUtils.mkdir_p(File.dirname(File.join(project, file)))
  FileUtils.cp(File.join(root, file), File.join(project, file))
end
FileUtils.cp_r(File.join(__dir__, "app", "."), project)
# A fledge.kdl makes the folder a project of its own, which Fledge names
# after the folder, at the version it gives.
File.write(File.join(project, "fledge.kdl"), "version \"#{spec.version}\"\n")
fledge = Gem.bin_path("fledge", "fledge")
system(RbConfig.ruby, fledge, "build", project, "--out", File.join(work, "dist"), exception: true)

# pym supports the Linux that Fledge's default runtime runs on, which is the
# floor that Fledge gives the platform. Fledge only warns when a gem's
# compiled file needs a newer glibc than the runtime, and writes the glibc
# that the app needs into a comment of its fledge.cfg (Fledge's
# docs/reference/built-app.md), so the gem of an app built on a newer Linux
# wouldn't start on an older one that the release supports.
floor = Fledge::Platform.local.linux_floor(opt_in: false)&.glibc
if floor
  config = Dir[File.join(work, "dist", "Pym-*", "fledge.cfg")].first || abort("fledge build wrote no app")
  needed = File.read(config)[/^# Needs glibc (\S+) or newer/, 1] || abort("#{config} gives no glibc")
  if Gem::Version.new(needed) > Gem::Version.new(floor)
    abort(<<~MESSAGE.tr("\n", " ").strip)
      The app needs glibc #{needed}, and pym's Linux gem has to run on glibc #{floor}, the oldest that Fledge's
      runtime runs on. Build it on a Linux with glibc #{floor}, as the app job of .github/workflows/gates.yml
      builds it. Fledge's warnings above name each compiled file that needs a newer one.
    MESSAGE
  end
end
