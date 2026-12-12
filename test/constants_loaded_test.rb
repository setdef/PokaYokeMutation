# frozen_string_literal: true

require_relative("support/required_constants")
require_relative("support/run_limits")
require_relative("support/work_progress")
require_relative("test_helper")

# Checks that each test file loads the files that define the constants it
# mentions. The test task loads the files in a random order, so a test file
# that leans on a constant another test file loaded fails when it runs
# alone, or when the order puts it first. Running each file in a process of its
# own would show that too, at the cost of a process for each of the test files.
#
# The check reads each of the project's files once, so it has an amount of
# work to do and no wait that can hang. How long that takes depends on the
# computer: on Windows, the first read of a file after a checkout can take
# milliseconds, and a busy computer took 53 seconds for what an idle one does
# in 2. So the test is bound by the work and not by the time: it fails once
# it has read no file for the RunLimits' stalled seconds (see WorkProgress),
# which only a runaway reaches, in place of the bound that the suite gives a
# test.
#
# The check can't see a file loaded by a `require` whose argument isn't a
# literal string. See RequiredConstants for
# what to write instead.
class ConstantsLoadedTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_every_test_file_loads_the_files_that_define_the_constants_it_mentions
    lacking = TimeBound.unbounded do
      WorkProgress.watching("The check", stalled: RunLimits::STALLED_SECONDS) { |progress| missing_constants(progress) }
    end

    assert_empty(lacking.reject { |_path, names| names.empty? }, "These files mention constants they do not load")
  end

  private def missing_constants(progress)
    required = RequiredConstants.new([File.join(ROOT, "lib"), File.join(ROOT, "test")])
    project_files.each do |path|
      required.add(path)
      progress.step
    end
    test_files.to_h do |path|
      [path.delete_prefix("#{ROOT}/"), required.missing_from(path).tap { progress.step }]
    end
  end

  private def project_files
    Dir.glob("{lib,tasks,test}/**/*.rb", base: ROOT).grep_v(%r{\Atest/fixtures/}).map { |path| File.join(ROOT, path) }
  end

  private def test_files
    project_files.grep(/_test\.rb\z/)
  end
end
