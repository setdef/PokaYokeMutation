# frozen_string_literal: true

require_relative("../test_helper")
require "tmpdir"

# RSpec reads settings of the machine that runs it: SPEC_OPTS, ~/.rspec, the
# options file in the XDG config folder, and .rspec and .rspec-local in the
# current folder. A test that sets none of them fails on a machine whose
# developer has set one. A process that a test starts gets, from `free`,
# variables that point at an empty home.
module RSpecEnvironment
  # The folder of test/fixtures that gives a project RSpec's configuration.
  PROJECT = "sample_rspec_project"
  public_constant(:PROJECT)

  def self.free(home, environment = {})
    { SPEC_OPTS: nil, HOME: home, XDG_CONFIG_HOME: home }.merge(environment)
  end

  # Yields +environment+, and, where one of the +parts+ of a project has
  # RSpec's configuration, with an empty home added to it that lasts as long as
  # the block. A part has it when it is the folder of test/fixtures that gives
  # it, or the files of a project that include a .rspec.
  def self.around(parts, environment, &)
    return yield(environment) unless parts.any? { |part| configured?(part) }

    Dir.mktmpdir("pym-rspec-home-") { |home| yield(free(home, environment)) }
  end

  def self.configured?(part)
    part == PROJECT || (part.is_a?(Hash) && part.key?(:".rspec"))
  end
  private_class_method(:configured?)
end
