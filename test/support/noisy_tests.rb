# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../test_helper")

# A test file for a project of the shelf kind, whose code writes to standard
# output as a project's own code, its children, and the programs it starts do.
module NoisyTests
  SOURCE = <<~RUBY.freeze
    require "test_helper"

    puts "from puts"
    $stdout.syswrite("from syswrite\\n")
    system(*#{LeanRuby::COMMAND.inspect}, "-e", "puts 'from a program'")

    class NoiseTest < Minitest::Test
      def test_noise
        puts "from a test"
        $stdout.syswrite("from a test's syswrite\\n")
        system(*#{LeanRuby::COMMAND.inspect}, "-e", "puts 'from a program of a test'")
        assert_equal(110, Price.taxed(100))
      end
    end
  RUBY
  public_constant(:SOURCE)
end
