# frozen_string_literal: true

require "rbconfig"

# Ruby as a test starts it for a program that needs neither RubyGems nor the
# suite's bundle, which a stand-in that sleeps, exits, or writes lines is. A
# Ruby that runs from `bundle exec` inherits RUBYOPT, so it loads RubyGems and
# sets up the suite's bundle before it runs anything: on a Windows machine that
# took 0.8 s, and 3.6 s with 16 starting at once, against 0.02 s and 0.07 s
# without. A program that requires a gem, or that runs code that calls RubyGems,
# starts with RbConfig.ruby instead. This file requires nothing from the suite,
# so that a program that a test starts can load it too.
module LeanRuby
  COMMAND = [RbConfig.ruby, "--disable=gems,rubyopt"].freeze
  public_constant(:COMMAND)
end
