# frozen_string_literal: true

require_relative("run_limits")
require_relative("sample_projects")

# SampleProjects for the tests that start whole runs of `pym verify`, each of
# which waits for a slot (see RunLimits) so that no more than a few such tests
# run at once. A test of SampleProjects itself starts none, so it includes
# SampleProjects alone and takes no slot.
module WholeRuns
  def self.included(base)
    base.include(SampleProjects)
    base.prepend(RunLimits::SLOTS)
  end
end
