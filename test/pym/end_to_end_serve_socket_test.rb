# frozen_string_literal: true

require_relative("../support/child_run")
require_relative("../support/folder_removal")
require_relative("../support/shared_run")
require_relative("../support/socket_client")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym serve socket` in a copy of a project with two files in scope,
# as a client other than the VS Code plugin runs it: it connects to the port
# that the server's line on standard error gives, configures the server, asks
# for every red rabbit, asks for the red rabbits in a range of one file to run
# through the poka-yokes, and hangs up. One server answers the tests that check
# that session. Another test hangs up as a verification starts.
class EndToEndServeSocketTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  PROJECT = "shelf_project"
  # `cents / 10` in `cents + (cents / 10)`, on line 6 of lib/price.rb.
  RANGE = { start: { line: 6, column: 14 }, end: { line: 6, column: 24 } }.freeze
  PORT = /:(\d+)\./
  WAIT_SECONDS = 120
  SESSION = SharedRun.new
  private_constant(:PROJECT, :RANGE, :PORT, :WAIT_SECONDS, :SESSION)

  # What the server answered, how it ended, what it wrote to standard output
  # and to standard error, what it left in its temporary folder, and whether
  # it wrote a report.
  Served = Data.define(:answers, :status, :out, :err, :left, :reports)
  private_constant(:Served)

  # Starts the server in a copy of the project, hands the block a client of
  # it, and gives what the block gives with how the server ended.
  def serving(&)
    in_copy(PROJECT) do |root|
      FolderRemoval.temporary("pym-serve-") { |folder| served(root, folder, &) }
    end
  end

  def served(root, folder, &)
    served = ChildRun.popen3(*command(folder), chdir: root) { |*pipes, child| talked(*pipes, child, &) }
    left = Dir.children(File.join(folder, "tmp"))
    Served.new(*served, left, File.exist?(File.join(root, "reports")))
  end

  # What the client got, how the server ended, and what it wrote to standard
  # output and to standard error.
  def talked(_input, output, errors, child)
    line = line_of(errors)
    answers = yield(SocketClient.connect(Integer(PORT.match(line)[1], 10)))
    [answers, child.value.exitstatus, output.read, line + errors.read]
  end

  def line_of(errors)
    return errors.gets if errors.wait_readable(WAIT_SECONDS)

    raise(Timeout::Error, "The server wrote no line on standard error in #{WAIT_SECONDS} seconds.")
  end

  def command(folder)
    temporary = File.join(folder, "tmp").tap { |path| Dir.mkdir(path) }
    [
      command_environment(temporary),
      *PymPaths::COMMAND,
      *serve_words,
      "--",
      *RunLimits::CONCURRENCY,
    ]
  end

  def serve_words
    ["serve", "socket", "--port", "0", "--address", SocketClient::LOOPBACK]
  end

  # The requests of a client's session, by what each checks, each with the
  # messages up to its answer.
  def session_of(client)
    {
      configure: client.request("configure", configFilePath: ".config/pym/config.kdl"),
      discover: client.request("discover"),
      tested: client.request("mutationTest", files: [{ path: "lib/price.rb", range: RANGE }]),
    }.transform_values { |id| client.until_answer(id) }
  end

  def session
    SESSION.outcome do
      serving do |client|
        answers = session_of(client)
        client.hang_up
        answers.merge(rest: client.rest)
      end
    end
  end

  def answer(name)
    session.answers[name].last
  end

  def test_configure_answers_with_the_version_of_the_protocol
    assert_equal({ version: "0.4.0" }, answer(:configure)[:result])
  end

  def test_discover_gives_every_file_in_scope
    assert_equal(%i[lib/price.rb lib/shelf.rb], answer(:discover).dig(:result, :files).keys.sort)
  end

  def test_a_ranged_mutation_test_notifies_each_result_within_the_range_and_answers_with_none
    *notes, done = session.answers[:tested]
    red_rabbits = notes.flat_map { |note| note.dig(:params, :files, :"lib/price.rb", :mutants) }

    assert_equal([{ files: {} }, false], [done[:result], red_rabbits.empty?])
  end

  def test_the_end_of_the_clients_input_ends_the_server_with_nothing_left_and_no_report_and_no_standard_output
    served = session

    assert_equal(
      [0, [], [], false, ""],
      [served.status, served.answers[:rest], served.left, served.reports, served.out],
      served.err
    )
  end

  def test_the_line_on_standard_error_says_who_can_connect
    assert_match(/\AListening on 127\.0\.0\.1:\d+\. Any user of this computer can connect\. /, session.err)
  end

  def test_the_end_of_the_connection_as_a_run_starts_stops_the_run_as_term_does
    served = serving do |client|
      client.request("configure")
      client.request("mutationTest")
      client.hang_up
      client.rest.map { |message| message[:result] }
    end

    assert_equal([143, [{ version: "0.4.0" }], []], [served.status, served.answers, served.left], served.err)
    assert_includes(served.err, "Stopping (TERM): ending the verification of a request, if one is going, and")
  end
end
