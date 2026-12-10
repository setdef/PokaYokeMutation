# frozen_string_literal: true

require_relative("../support/child_run")
require_relative("../support/folder_removal")
require_relative("../support/noisy_tests")
require_relative("../support/served_client")
require_relative("../support/shared_run")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym serve stdio` as the VS Code plugin runs it, in a copy of a
# project with two files in scope: it configures the server, asks for every
# red rabbit, asks again for those of the file that changed, asks for the red
# rabbits in a range of one file to run through the poka-yokes, sends a request
# the server refuses, and ends the input, as the plugin does when VS Code
# closes. One server answers the tests that check that session. Another test
# ends the input as a verification starts.
class EndToEndServeTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  PROJECT = "shelf_project"
  # `cents / 10` in `cents + (cents / 10)`, on line 6 of lib/price.rb.
  RANGE = { start: { line: 6, column: 14 }, end: { line: 6, column: 24 } }.freeze
  SESSION = SharedRun.new
  private_constant(:PROJECT, :RANGE, :SESSION)

  # What the server answered, how it ended, what it wrote on standard error,
  # what it left in its temporary folder, and whether it wrote a report.
  Served = Data.define(:answers, :status, :err, :left, :reports)
  private_constant(:Served)

  # Starts the server in a copy of the project, hands the block a client of
  # it and the copy's root, and gives what the block gives with how the
  # server ended.
  def serving(&)
    in_copy(PROJECT) do |root|
      FolderRemoval.temporary("pym-serve-") { |folder| served(root, folder, &) }
    end
  end

  def served(root, folder)
    err = File.join(folder, "err")
    answers, status = ChildRun.popen3(*command(folder), chdir: root, err:) do |input, output, _, child|
      [yield(ServedClient.new(input, output), root), child.value]
    end
    left = Dir.children(File.join(folder, "tmp"))
    Served.new(answers, status.exitstatus, File.read(err), left, File.exist?(File.join(root, "reports")))
  end

  def command(folder)
    temporary = File.join(folder, "tmp").tap { |path| Dir.mkdir(path) }
    [command_environment(temporary), *PymPaths::COMMAND, "serve", "stdio", "--", *RunLimits::CONCURRENCY]
  end

  # The path that the plugin sends when a file changes: the whole path, with
  # the separator and the case of the drive's letter that VS Code gives.
  def as_editor_gives(root, name)
    File.join(root, name).tr("/", File::ALT_SEPARATOR || "/").sub(/\A[A-Z]:/, &:downcase)
  end

  # The requests of the plugin's session, by what each checks, each with
  # the messages up to its answer.
  def plugin_session(client, root)
    {
      configure: client.request("configure", configFilePath: ".config/pym/config.kdl"),
      discover: client.request("discover"),
      changed: client.request("discover", files: [{ path: as_editor_gives(root, "lib/shelf.rb") }]),
      tested: client.request("mutationTest", files: [{ path: "lib/price.rb", range: RANGE }]),
      refused: client.request("discover", files: "lib"),
    }.transform_values { |id| client.until_answer(id) }
  end

  def session
    SESSION.outcome do
      serving do |client, root|
        answers = plugin_session(client, root)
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

  def test_discover_of_a_whole_path_as_an_editor_gives_it_gives_that_file
    assert_equal(%i[lib/shelf.rb], answer(:changed).dig(:result, :files).keys)
  end

  def test_a_ranged_mutation_test_notifies_each_result_within_the_range_and_answers_with_none
    *notes, done = session.answers[:tested]
    red_rabbits = notes.flat_map { |note| note.dig(:params, :files, :"lib/price.rb", :mutants) }
    outside = red_rabbits.reject { |each| each[:location] in { start: { column: 14.. }, end: { column: ..24 } } }

    assert_equal([{ files: {} }, false, []], [done[:result], red_rabbits.empty?, outside])
  end

  def test_a_refused_request_gets_its_error_and_the_server_goes_on
    assert_equal([-32_602, 0], [answer(:refused).dig(:error, :code), session.status])
  end

  def test_the_end_of_the_input_ends_the_server_with_nothing_left_and_no_report
    served = session

    assert_equal([0, [], [], false], [served.status, served.answers[:rest], served.left, served.reports], served.err)
  end

  def test_the_end_of_the_input_as_a_run_starts_stops_the_run_as_term_does
    served = serving do |client|
      client.request("configure")
      client.request("mutationTest")
      client.hang_up
      client.rest.map { |message| message[:result] }
    end

    assert_equal([143, [{ version: "0.4.0" }], []], [served.status, served.answers, served.left], served.err)
    assert_includes(served.err, "Stopping (TERM): ending the verification of a request, if one is going, and")
  end

  def test_a_project_whose_poka_yokes_write_to_standard_output_leaves_the_protocols_stream_whole
    served = serving do |client, root|
      File.write(File.join(root, "test/noise_test.rb"), NoisyTests::SOURCE)
      answered = client.until_answer(client.request("mutationTest", files: [{ path: "lib/price.rb" }]))
      client.hang_up
      [answered.last[:result], client.rest]
    end

    assert_equal([0, [{ files: {} }, []]], [served.status, served.answers], served.err)
  end
end
