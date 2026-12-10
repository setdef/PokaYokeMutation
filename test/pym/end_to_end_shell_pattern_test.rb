# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "shellwords"
require "tmpdir"

# Runs `pym verify` as a user types it in each shell of the system, with a
# `--scope` pattern in double quotes, and checks which files `pym` makes red
# rabbits from. On Windows, Ruby expands the pattern into the files that match
# it before any Ruby code runs, in cmd.exe and in PowerShell alike, and
# `--scope` takes each of those files as a word of its own. Elsewhere the
# shell passes the pattern as it is.
class EndToEndShellPatternTest < Minitest::Test
  parallelize_me!

  include WholeRuns

  PATTERN = "lib/**/*.rb"
  PROJECT = {
    "lib/discount.rb": "def discount(total) = (total >= 100) ? 10 : 0\n",
    "lib/shipping/rate.rb": "def rate(weight) = weight * 2\n",
    "test/shop_test.rb": <<~RUBY,
      require "minitest/autorun"
      require_relative "../lib/discount"
      require_relative "../lib/shipping/rate"

      class ShopTest < Minitest::Test
        parallelize_me!

        def test_a_total_of_100_gets_a_discount = assert_equal(10, discount(100))
        def test_a_parcel_of_3_kilograms_costs_6 = assert_equal(6, rate(3))
      end
    RUBY
  }.freeze
  WORDS = ["verify", "--scope", PATTERN, "--reporters", "json", *RunLimits::CONCURRENCY].freeze
  IN_SCOPE = [0, ["lib/discount.rb", "lib/shipping/rate.rb"], ""].freeze
  private_constant(:PATTERN, :PROJECT, :WORDS, :IN_SCOPE)

  # The shells of the system, each a method that gives the command that runs
  # the command `words` in it, given a folder for a script.
  def shells
    Gem.win_platform? ? %i[cmd powershell] : %i[sh]
  end

  # Every word in double quotes, as a user types the pattern.
  def quoted(words)
    each = words.map { |word| %("#{word}") }
    each.join(" ")
  end

  def cmd(folder, words)
    script = File.join(folder, "pym.cmd")
    File.binwrite(script, "@#{quoted(words)}\r\n@exit /b %ERRORLEVEL%\r\n")
    ["cmd.exe", "/d", "/c", script]
  end

  def powershell(_folder, words)
    script = "& #{quoted(words)}\nexit $LASTEXITCODE\n"
    ["powershell.exe", "-NoProfile", "-NonInteractive", "-EncodedCommand", [script.encode("UTF-16LE")].pack("m0")]
  end

  def sh(_folder, words)
    line = words.map { |word| (word == PATTERN) ? %("#{word}") : word.shellescape }
    ["sh", "-c", line.join(" ")]
  end

  def scope_in(shell, words)
    Dir.mktmpdir("pym-shell-") do |folder|
      in_copy(PROJECT) do |root|
        variables = command_environment(folder)
        out, err, status = ChildRun.capture3_in(root, variables, public_send(shell, folder, words), folder)
        [status.exitstatus, files_in(root), (status.success? ? "" : "#{out}#{err}")]
      end
    end
  end

  def files_in(root)
    report = File.join(root, "reports", "mutation", "mutation.json")
    File.exist?(report) ? JSON.parse(File.read(report))["files"].keys.sort : []
  end

  def test_the_files_that_a_pattern_in_double_quotes_matches_are_in_scope_in_each_shell_of_the_system
    outcomes = shells.to_h { |shell| [shell, scope_in(shell, [*PymPaths::COMMAND, *WORDS])] }

    assert_equal(shells.to_h { |shell| [shell, IN_SCOPE] }, outcomes)
  end
end
