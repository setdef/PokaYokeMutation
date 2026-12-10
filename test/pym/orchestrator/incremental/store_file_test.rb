# frozen_string_literal: true

require_relative("../../../support/refused_new_files")
require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../support/unreadable_file")
require_relative("../../../test_helper")
require "fileutils"
require "json"
require "minitest/mock"

module PokaYokeMutation
  # Checks what a store does with the text of its file, which comes from the
  # project's folder, and when it writes the file.
  #
  # This class runs serially because its tests replace `File.read`, `File.rename` and `File.open`, which every thread
  # shares.
  class StoreFileTest < Minitest::Test
    include SampleValues
    include StoreRun
    include RefusedNewFiles
    include UnreadableFile::GivenBack

    def put(content)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, content)
    end

    def line
      @store.recall([red_rabbit_test], evidence).line
    end

    # Is interrupted before any result comes in, as a signal ends a run.
    def interrupted_runs
      runs = Object.new
      runs.define_singleton_method(:run_all) { |_runs| raise(Interrupt) }
      runs
    end

    def interrupted_rerun(changed = evidence)
      to_run = [red_rabbit_test]
      assert_raises(Interrupt) { @store.recall(to_run, changed).run_all(to_run, interrupted_runs) { nil } }
    end

    def test_a_file_that_is_not_valid_utf_8_recalls_a_rerun_with_a_reason_that_is
      put("caf\xE9")

      assert_equal([true, true], [line.valid_encoding?, line.include?("JSON::ParserError: ")])
    end

    def test_a_file_that_the_account_cant_read_recalls_a_rerun_that_says_so
      put("{}")
      make_unreadable(path)

      assert_match(/\(Errno::EACCES: /, line)
    end

    # Ruby reads a file in the default external encoding, which LANG=C makes
    # US-ASCII, and the stored results can hold any text.
    def test_the_file_is_read_as_utf_8_whatever_the_default_external_encoding
      rerun_with(@store.recall([red_rabbit_test], evidence))
      real = File.method(:read)
      encodings = []
      reader = -> (file, **options) { real.call(file, **options).tap { encodings << options[:encoding] } }
      File.stub(:read, reader) { line }

      assert_equal([Encoding::UTF_8], encodings)
    end

    def test_the_time_is_stored_as_utc
      clock = -> { Time.new(2026, 12, 1, 3, 14, 3, "-06:00") }
      rerun_with(store_with(clock).recall([red_rabbit_test], evidence))

      assert_equal("2026-12-01T09:14:03Z", JSON.parse(File.read(path))["stored_at"])
    end

    def test_a_rerun_that_stops_before_any_run_ends_stores_nothing
      interrupted_rerun

      refute_path_exists(path)
    end

    def test_a_rerun_that_stops_before_any_run_ends_leaves_the_file_as_it_was
      rerun_with(@store.recall([red_rabbit_test], evidence))
      before = File.read(path)
      interrupted_rerun(evidence(scope: "b" * 64))

      assert_equal(before, File.read(path))
    end

    # The file of an earlier run, and a rerun after a change, with File.rename
    # standing for `rename`.
    def replaced_with(rename, raised)
      rerun_with(@store.recall([red_rabbit_test], evidence))
      before = File.read(path)
      error = File.stub(:rename, rename) do
        assert_raises(raised) { rerun_with(@store.recall([red_rabbit_test], evidence(scope: "b" * 64))) }
      end
      [error, before]
    end

    def test_a_stop_before_the_new_file_takes_the_old_ones_place_leaves_the_old_whole_and_nothing_beside_it
      _, before = replaced_with(-> (*) { raise(Interrupt) }, Interrupt)

      assert_equal([before, ["pym-incremental.json"]], [File.read(path), Dir.children(File.dirname(path))])
    end

    # Windows refuses to replace a file that a process holds open.
    def test_a_file_that_the_system_wont_let_the_new_one_replace_stops_the_run_and_stays_whole
      error, before = replaced_with(-> (*) { raise(Errno::EACCES, "rename") }, Orchestrator::ProjectOutput::OutputFile::WriteError)

      refusal = %r{\Apym couldn't write reports/pym-incremental\.json: Permission denied}

      assert_match(refusal, error.message)
      assert_equal([before, ["pym-incremental.json"]], [File.read(path), Dir.children(File.dirname(path))])
    end

    def stored_evidence
      JSON.parse(File.read(path))["evidence"]
    end

    def test_a_read_only_file_is_replaced
      rerun_with(@store.recall([red_rabbit_test], evidence))
      File.chmod(0o444, path)
      changed = evidence(scope: "b" * 64)
      rerun_with(@store.recall([red_rabbit_test], changed))

      assert_equal(changed.as_json, stored_evidence)
    end

    # A file where the folder should be, which every system refuses to make a
    # folder over.
    def test_a_folder_that_the_run_cant_make_stops_a_rerun_before_any_red_rabbit_runs
      File.write(File.join(@root, "reports"), "")
      runs = RedRabbitTests.new([red_rabbit_result])

      assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { @store.recall([red_rabbit_test], evidence).run_all([red_rabbit_test], runs) { nil } }
      assert_nil(runs.given)
    end

    def test_a_folder_that_the_system_wont_let_the_run_make_a_file_in_stops_a_rerun_before_any_red_rabbit_runs
      runs = RedRabbitTests.new([red_rabbit_result])
      to_run = [red_rabbit_test]

      refusing_new_files { assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { @store.recall(to_run, evidence).run_all(to_run, runs) { nil } } }
      assert_nil(runs.given)
    end

    def test_a_run_that_reuses_every_result_makes_no_file_to_check_that_the_results_can_be_stored
      rerun_with(@store.recall([red_rabbit_test], evidence))

      given, yielded = refusing_new_files { rerun_with(@store.recall([red_rabbit_test], evidence)) }

      assert_equal([nil, [red_rabbit.id]], [given, yielded.map { |result| result.red_rabbit.id }])
    end
  end
end
