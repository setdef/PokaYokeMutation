# frozen_string_literal: true

require "English"
require "rbconfig"
require "tmpdir"
require_relative "sample_copy"

# The gem, installed into a folder of its own, and the ways a user runs it.
class InstalledGem
  # What the computer that runs the check sets for this repository's bundle, and
  # for the projects that its tests verify, which a user's shell doesn't have.
  UNSET = %w[BUNDLE_FROZEN BUNDLE_GEMFILE BUNDLE_PATH PYM_PROJECT_RUBY PYM_PROJECT_RUBY_VERSION].freeze
  # Puts its first argument first on the PATH, then runs the command that the
  # arguments after its second spell, in the folder that the second is.
  WITH_ANOTHER_PATH = <<~RUBY
    first, folder, *command = ARGV
    ENV["PATH"] = [first, ENV.fetch("PATH")].join(File::PATH_SEPARATOR)
    system(*command, chdir: folder, exception: true)
  RUBY
  private_constant(:UNSET, :WITH_ANOTHER_PATH)

  def initialize(home, version)
    @home = home
    @version = version
  end

  # Installs the gem at the path +packed+.
  def install(packed)
    install = ["install", "--local", "--no-document", "--install-dir", @home, packed]
    system(RbConfig.ruby, "-S", "gem", *install, exception: true)
  end

  # RubyGems' script for the executable, as a user's shell runs it, with the
  # installed gem where RubyGems looks first.
  def program
    [RbConfig.ruby, File.join(@home, "bin", "pym")]
  end

  # A shell that finds +ruby+ first on its PATH, where the project's Ruby is
  # +projects+.
  def environment(ruby, projects: ruby)
    path = [File.dirname(ruby), ENV.fetch("PATH")].join(File::PATH_SEPARATOR)
    given = { GEM_HOME: @home, CHECKED_RUBY: projects, PATH: path }
    given.transform_keys(&:to_s).merge(UNSET.to_h { |name| [name, nil] })
  end

  # Checks that the command prints the gem's version.
  def print_version
    printed = IO.popen(environment(RbConfig.ruby), [*program, "--version"], &:read)
    return if $CHILD_STATUS.success? && printed.chomp == @version

    abort("pym --version printed #{printed.inspect}, not #{@version}")
  end

  # Verifies +project+, whose Ruby is +ruby+, with the installed command, which
  # runs on the Ruby that installed the gem.
  def verify(project, ruby)
    environment = environment(ruby)
    flags = SampleCopy.flags_after_refusal(environment, program, project)
    system(environment, *program, "verify", *flags, chdir: project, exception: true)
  end

  # Verifies +project+ as a project whose Gemfile lists pym, whose
  # Ruby is +ruby+, without the network.
  def verify_in_bundle(project, ruby)
    environment = environment(ruby)
    bundle = bundle_with_pym(environment, ruby, project, "minitest")
    flags = SampleCopy.flags_after_refusal(environment, [*bundle, "exec", "pym"], project)
    system(environment, *bundle, "exec", "pym", "verify", *flags, chdir: project, exception: true)
  end

  # Verifies +project+, whose Ruby is +ruby+, inside `bundle exec` in another
  # folder, whose Gemfile lists pym, with the PATH changed there so that it
  # finds +ruby+ first. Bundler keeps the PATH from before `bundle exec`, which
  # finds the Ruby that installed the gem.
  def verify_inside_another_bundle(project, ruby)
    flags = SampleCopy.flags_after_refusal(environment(ruby), program, project)
    environment = environment(RbConfig.ruby, projects: ruby)
    Dir.mktmpdir("pym-other-bundle") do |folder|
      bundle = bundle_with_pym(environment, RbConfig.ruby, folder)
      change = [RbConfig.ruby, "-e", WITH_ANOTHER_PATH, File.dirname(ruby), project]
      system(environment, *bundle, "exec", *change, *program, "verify", *flags, chdir: folder, exception: true)
    end
  end

  # Writes a Gemfile that lists pym and +others+ in +folder+, installs its
  # bundle without the network, and returns the command of +ruby+'s Bundler.
  private def bundle_with_pym(environment, ruby, folder, *others)
    lines = others.map { |name| "gem \"#{name}\"\n" }
    File.write(File.join(folder, "Gemfile"), <<~GEMFILE)
      source "https://rubygems.org"
      #{lines.join}gem "pym", "#{@version}"
    GEMFILE
    bundle = [ruby, "-S", "bundle"]
    system(environment, *bundle, "install", "--local", chdir: folder, exception: true)
    bundle
  end
end
