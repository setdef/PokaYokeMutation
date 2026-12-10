# frozen_string_literal: true

require_relative("../test_helper")
require "rspec/core"

# This process reads none of the settings that RSpecEnvironment names, because
# ConfigurationOptions has no file or variable to read from. The environment of
# this process is not changed, since every thread of the suite shares it.
module RSpecSettings
  # What ConfigurationOptions reads settings from: the options files, and
  # SPEC_OPTS.
  module NoSources
    private def file_options
      []
    end

    private def env_options
      {}
    end
  end

  # A NameError, where a version of RSpec has no such method to replace.
  NoSources.private_instance_methods.each { |name| RSpec::Core::ConfigurationOptions.instance_method(name) }
  RSpec::Core::ConfigurationOptions.prepend(NoSources)
end
