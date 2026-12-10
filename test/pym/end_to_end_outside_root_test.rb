# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on projects with a symbolic link to a
# file outside the project's root, or to nothing, which the run must refuse
# before it reads the file as source or loads it as a test.
class EndToEndOutsideRootTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  def run_with_link(link, source)
    Dir.mktmpdir("pym-outside-") do |outside|
      file = File.join(outside, "outside.rb")
      File.write(file, source)
      outcome = run_in_copy("sample_project") { |root| File.symlink(file, File.join(root, link)) }
      yield(outcome, file)
    end
  end

  def test_a_source_file_that_is_a_link_to_a_file_outside_the_root_stops_the_run_before_it_reads_the_file
    run_with_link("lib/linked.rb", "BUG = 1 + 1\n") do |outcome, file|
      real = File.realpath(file)

      assert_equal([2, ""], [outcome.status, outcome.out])
      assert_includes(outcome.err, %(A pattern matches "lib/linked.rb", whose real path "#{real}" is outside))
    end
  end

  def test_a_test_file_that_is_a_link_to_a_file_outside_the_root_stops_the_run_before_it_loads_the_file
    Dir.mktmpdir("pym-marker-") do |marked|
      marker = File.join(marked, "loaded")
      run_with_link("test/linked_test.rb", "File.write(#{marker.dump}, \"\")\n") do |outcome, _file|
        assert_equal([2, ""], [outcome.status, outcome.out])
        assert_includes(outcome.err, %(A pattern matches "test/linked_test.rb", whose real path))
        refute_path_exists(marker)
      end
    end
  end

  def test_a_source_file_that_is_a_link_to_nothing_stops_the_run_naming_the_link
    outcome = run_in_copy("sample_project") { |root| File.symlink("no_such_file.rb", File.join(root, "lib/linked.rb")) }

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, %(A pattern matches "lib/linked.rb", a symbolic link that leads to nothing))
    refute_bug_report(outcome.err, "ENOENT")
  end

  def test_a_test_file_that_is_a_link_to_nothing_stops_the_run_naming_the_link
    outcome = run_in_copy("sample_project") do |root|
      File.symlink("no_such_test.rb", File.join(root, "test/linked_test.rb"))
    end

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, %(A pattern matches "test/linked_test.rb", a symbolic link that leads to nothing))
    refute_bug_report(outcome.err, "ENOENT")
  end

  def test_a_source_file_that_is_a_link_that_loops_stops_the_run_naming_the_link
    outcome = run_in_copy("sample_project") { |root| File.symlink("linked.rb", File.join(root, "lib/linked.rb")) }

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, %(A pattern matches "lib/linked.rb", a symbolic link that leads to nothing))
    refute_bug_report(outcome.err, "ELOOP")
  end
end
