# frozen_string_literal: true

require_relative("../test_helper")
require "pym/shared_kernel/verification/project/ruby"
require "rbconfig"

module PokaYokeMutation
  # The Ruby that runs the suite, for a test whose project runs on it.
  module ::SuitesRuby
    RUBY = SharedKernel::Verification::Project::Ruby.new(path: RbConfig.ruby, version: RUBY_VERSION)
    # The variables that name it, for a command that a test runs in this
    # process, which then doesn't look for a `ruby`.
    ENVIRONMENT = { RUBY.class::PATH_VARIABLE => RUBY.path, RUBY.class::VERSION_VARIABLE => RUBY.version }.freeze
    public_constant(:RUBY, :ENVIRONMENT)
  end
end
