# frozen_string_literal: true

require_relative("../support/folder_removal")
require_relative("../support/short_folder_name")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, with its temporary folder given by the
# 8.3 short name that Windows gives a long-named folder, as it gives the
# temporary folder of a CI runner (see ShortFolderName). `pym` makes the cache
# and a folder for each fresh process or fork parent there, and a file for
# the standard error of each parse worker, and deletes them. Where the system
# has one name for a folder, the run is as in any other temporary folder.
class EndToEndShortTemporaryFolderTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  FILE = "lib/shop/price.rb"
  FLAGS = ["--scope", FILE, "--andon", "50", "--log-level", "warn"].freeze
  private_constant(:FILE, :FLAGS)

  def verified
    FolderRemoval.temporary("pym-short-temporary-folder-") do |folder|
      run_in_copy("sample_project", *FLAGS, temporary: ShortFolderName.of(folder))
    end
  end

  def statuses(report)
    found = report.dig("files", FILE, "mutants").map { |red_rabbit| red_rabbit["status"] }
    found.uniq.sort!
  end

  def test_a_run_gives_each_red_rabbit_its_status_and_deletes_every_temporary_file_it_made
    outcome = verified

    assert_equal(
      [0, "", %w[Ignored Killed Survived], []],
      [outcome.status, outcome.err, statuses(outcome.report), outcome.leftovers]
    )
  end
end
