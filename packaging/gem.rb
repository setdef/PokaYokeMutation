# frozen_string_literal: true

# Packs the app that build.rb built into the gem `pym` for the platform that
# Fledge built it for, in tmp/app/gem: the app in app/, beside the gem's own
# files, whose executable, exe/pym, starts the app. Run it in the
# repository's folder, after build.rb, on any Ruby, as `ruby packaging/gem.rb`.
require "fileutils"
require "rbconfig"
require "rubygems"

root = File.expand_path("..", __dir__)
source = Gem::Specification.load(File.join(root, "pym.gemspec"))
app = Dir[File.join(root, "tmp", "app", "dist", "Pym-*")].find { |path| File.directory?(path) } or
  abort("build.rb has built no app")
work = File.join(root, "tmp", "app", "gem")
FileUtils.rm_rf(work)
FileUtils.mkdir_p(work)
FileUtils.cp_r(app, File.join(work, "app"))
# The app holds the orchestrator and its gems, beside the gem's own files,
# which the launcher needs.
own = source.files
own.each do |file|
  FileUtils.mkdir_p(File.dirname(File.join(work, file)))
  FileUtils.cp(File.join(root, file), File.join(work, file))
end

spec = source.dup
# Fledge names the app's folder for its platform, which is the platform
# that RubyGems knows the gem by.
spec.platform = Gem::Platform.new(File.basename(app).delete_prefix("Pym-"))
packed = Dir.glob("app/**/*", File::FNM_DOTMATCH, base: work).reject { |path| File.directory?(File.join(work, path)) }
spec.files = [*own, *packed]
File.write(File.join(work, "pym.gemspec"), spec.to_ruby)
system(RbConfig.ruby, "-S", "gem", "build", "pym.gemspec", chdir: work, exception: true)
