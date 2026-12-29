# frozen_string_literal: true

require "English"
require "rbconfig"
require_relative "sample_copy"

# The gem, installed into a folder of its own, and the ways a user runs it.
class InstalledGem
  # What the computer that runs the check sets for this repository's bundle, and
  # for the projects that its tests verify, which a user's shell doesn't have.
  UNSET = %w[BUNDLE_FROZEN BUNDLE_GEMFILE BUNDLE_PATH PYM_PROJECT_RUBY PYM_PROJECT_RUBY_VERSION].freeze
  private_constant(:UNSET)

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

  # The project's Ruby goes in a variable of the check's, because pym unsets the
  # variables that name it in every process that it starts.
  def environment
    { GEM_HOME: @home, CHECKED_RUBY: RbConfig.ruby }.transform_keys(&:to_s).merge(UNSET.to_h { |name| [name, nil] })
  end

  # Checks that the command prints the gem's version.
  def print_version
    printed = IO.popen(environment, [*program, "--version"], &:read)
    return if $CHILD_STATUS.success? && printed.chomp == @version

    abort("pym --version printed #{printed.inspect}, not #{@version}")
  end

  # Verifies +project+ with the installed command.
  def verify(project)
    flags = SampleCopy.flags_after_refusal(environment, program, project)
    system(environment, *program, "verify", *flags, chdir: project, exception: true)
  end

  # Verifies +project+ as a project whose Gemfile lists pym, with the gems that
  # this Ruby and the check's install have, and without the network.
  def verify_in_bundle(project)
    File.write(File.join(project, "Gemfile"), <<~GEMFILE)
      source "https://rubygems.org"
      gem "minitest"
      gem "pym", "#{@version}"
    GEMFILE
    bundle = [RbConfig.ruby, "-S", "bundle"]
    system(environment, *bundle, "install", "--local", chdir: project, exception: true)
    flags = SampleCopy.flags_after_refusal(environment, [*bundle, "exec", "pym"], project)
    system(environment, *bundle, "exec", "pym", "verify", *flags, chdir: project, exception: true)
  end
end
