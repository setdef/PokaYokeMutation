# frozen_string_literal: true

require_relative("../test_helper")
require "open3"
require "rbconfig"

# What a command takes for the project's root when it starts in a folder, which
# only a process that starts there can show, since a test must not change the
# working folder of the process that runs it.
module SettingsRoot
  LIB = File.expand_path("../../lib", __dir__)
  PROGRAM = [
    "-I",
    LIB,
    "-r",
    "pym/namespace",
    "-r",
    "pym/orchestrator/cli/settings",
    "-e",
    "puts(PokaYokeMutation.module_eval('Orchestrator::CLI::Settings').new.root)",
  ].freeze
  private_constant(:LIB, :PROGRAM)

  # The root that the settings of a command take in a process that starts in
  # +folder+.
  def self.from(folder)
    out, err, status = Open3.capture3(RbConfig.ruby, *PROGRAM, chdir: folder)
    raise(err) unless status.success?

    out.chomp
  end
end
