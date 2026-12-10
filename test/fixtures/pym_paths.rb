# frozen_string_literal: true

require "rbconfig"
require_relative("lean_ruby")

# Where a test that starts `pym` in a separate process finds it. It requires
# nothing from the suite, so that a program that a test starts can load it too.
module PymPaths
  LIB = File.expand_path("../../lib", __dir__)
  EXE = File.expand_path("../../exe/pym", __dir__)
  # The program that runs `pym` as its Fledge app runs it.
  PROGRAM = File.expand_path("pym_program.rb", __dir__)
  # Ruby with the library on its load path, and the command that runs
  # `pym` with it.
  RUBY = [RbConfig.ruby, "-I", LIB].freeze
  COMMAND = [*RUBY, PROGRAM].freeze
  # The same, for a program that needs the library but no RubyGems (see
  # LeanRuby).
  LEAN_RUBY = [*LeanRuby::COMMAND, "-I", LIB].freeze
  public_constant(:LIB, :EXE, :PROGRAM, :RUBY, :COMMAND, :LEAN_RUBY)
end
