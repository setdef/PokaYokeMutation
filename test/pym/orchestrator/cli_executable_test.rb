# frozen_string_literal: true

require "rbconfig"
require_relative("../../fixtures/pym_paths")
require_relative("../../support/child_run")
require_relative("../../support/locked_gems")
require_relative("../../test_helper")

# Checks `pym` as its app runs it: a fresh process, real streams, and a real
# exit status.
class CLIExecutableTest < Minitest::Test
  parallelize_me!

  # Prism and refract cost most of a run's start-up, and only `pym verify`
  # uses them. The probe prints each of them that the other commands load.
  NO_PARSER_PROBE = <<~RUBY
    require "stringio"
    require "pym/orchestrator/cli"
    module PokaYokeMutation
      [["--version"], ["help"], ["help", "verify"]].each { |argv| Orchestrator::CLI.call(argv, stdout: StringIO.new) }
      puts($LOADED_FEATURES.grep(%r{/(?:prism|refract)(?:/|\\.rb\\z)}))
    end
  RUBY
  private_constant(:NO_PARSER_PROBE)

  def test_version_goes_to_standard_output
    out, err, status = pym("--version")

    assert_equal(["#{PokaYokeMutation::VERSION}\n", "", 0], [out, err, status.exitstatus])
  end

  def test_an_unknown_command_goes_to_standard_error_with_status_two
    out, err, status = pym("frobnicate")

    assert_equal(["", 2], [out, status.exitstatus])
    assert_includes(err, %(Unknown command "frobnicate"))
  end

  def test_the_version_and_the_help_load_neither_prism_nor_refract
    out, _err, status = ChildRun.capture3(*PymPaths::RUBY, "-e", NO_PARSER_PROBE)

    assert_equal([0, ""], [status.exitstatus, out])
  end

  def test_the_gemspec_ships_the_executable
    spec = Gem::Specification.load(File.expand_path("../../../pym.gemspec", __dir__))

    assert_equal([["pym"], true], [spec.executables, spec.files.include?("exe/pym")])
  end

  def test_a_closed_standard_output_ends_the_command_quietly_as_sigpipe_ends_a_program
    assert_equal([141, ""], closed("--version", stream: :out))
  end

  def test_a_closed_standard_error_ends_the_command_quietly_as_sigpipe_ends_a_program
    assert_equal([141, ""], closed("frobnicate", stream: :err))
  end

  private def closed(*argv, stream:)
    reader, writer = IO.pipe
    gone_reader, gone_writer = IO.pipe
    gone_reader.close
    streams = (stream == :out) ? { out: gone_writer, err: writer } : { out: writer, err: gone_writer }
    pid = Process.spawn(LockedGems.environment, *PymPaths::COMMAND, *argv, **streams)
    [writer, gone_writer].each(&:close)
    status = Process.wait2(pid).last
    [status.exitstatus, reader.read]
  ensure
    reader&.close
  end

  private def pym(*argv)
    ChildRun.capture3(*PymPaths::COMMAND, *argv)
  end
end
