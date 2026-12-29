# frozen_string_literal: true

# Builds the orchestrator into a Fledge app for the platform of the computer
# it runs on, and has Fledge write the app's gems, in tmp/app/dist: pym's gem
# for that platform, and the gem for every platform that pym doesn't have a gem
# for, whose installation stops and says so. Run it in this folder, with the tools that
# mise.toml pins here and in the repository's folder, as
# `mise x -- ruby build.rb`.
#
# Fledge puts the whole of a project's folder in the app, and the
# repository's folder holds the tests, the tools' bundle, and the docs, so
# the build copies the files that pym.gemspec lists into a folder of its own,
# with pym.gemspec and the files in app/ beside them: the program, fledge.kdl,
# and the Gemfile, the lockfile, and the cached gems of the app's bundle.
#
# That folder is outside the repository, because Fledge asks Git what a
# folder in a repository ignores, and Git refuses to answer in a container
# whose user doesn't own the checkout, as in a container job of GitHub
# Actions.
require "bundler"
require "fileutils"
require "tmpdir"

# The oldest glibc that the gem for each Linux platform runs on, which is the
# oldest that Fledge's default runtime for it runs on.
OLDEST_GLIBC = { "x86_64-linux": "2.28", "aarch64-linux": "2.39" }.freeze

root = File.expand_path("..", __dir__)
spec = Bundler.load_gemspec(File.join(root, "pym.gemspec"))
work = File.join(root, "tmp", "app")
FileUtils.rm_rf(work)
FileUtils.mkdir_p(work)
Dir.mktmpdir("pym-app") do |folder|
  project = File.join(folder, "pym")
  [*spec.files, "pym.gemspec"].each do |file|
    FileUtils.mkdir_p(File.dirname(File.join(project, file)))
    FileUtils.cp(File.join(root, file), File.join(project, file))
  end
  FileUtils.cp_r(File.join(__dir__, "app", "."), project)
  system("fledge", "build", project, "--out", File.join(work, "dist"), exception: true)
end

# Fledge only warns when a gem's compiled file needs a newer glibc than its
# runtime, and writes the glibc that the app needs into a comment of its
# fledge.cfg (Fledge's docs/reference/built-app.md), so the gem of an app built
# on a newer Linux wouldn't start on an older one that the release supports.
config = Dir[File.join(work, "dist", "Pym-*", "fledge.cfg")].first || abort("fledge build wrote no app")
platform = File.basename(File.dirname(config)).delete_prefix("Pym-")
oldest = OLDEST_GLIBC[platform.to_sym]
if oldest
  needed = File.read(config)[/^# Needs glibc (\S+) or newer/, 1] || abort("#{config} gives no glibc")
  if Gem::Version.new(needed) > Gem::Version.new(oldest)
    abort(<<~MESSAGE.tr("\n", " ").strip)
      The app needs glibc #{needed}, and pym's gem for #{platform} has to run on glibc #{oldest}. Build it on a Linux
      with glibc #{oldest}, as the app job of .github/workflows/ci.yml does. Fledge's warnings above name each
      compiled file that needs a newer one.
    MESSAGE
  end
end
