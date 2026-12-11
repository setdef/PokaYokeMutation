# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/mutation_server/configuration"
require "tmpdir"

module PokaYokeMutation
  # Checks that a request gets no option that is for a verification of the whole
  # plan, whatever the configuration file gives.
  class MutationServerConfigurationIgnoredOptionsTest < Minitest::Test
    parallelize_me!

    KDL = <<~KDL
      reporters json
      incremental #true
      open-report #true
      green-rabbit-test-only #true
    KDL
    IGNORED = { reporters: [], incremental: false, open_report: false, green_rabbit_test_only: false }.freeze
    private_constant(:KDL, :IGNORED)

    def test_a_request_ignores_the_options_that_are_for_a_verification_of_the_whole_plan
      config = Dir.mktmpdir do |root|
        FileUtils.mkdir_p([File.join(root, "test"), File.join(root, ".config/pym")])
        File.write(File.join(root, ".config/pym/config.kdl"), KDL)
        Orchestrator::MutationServer::Configuration.new(File.realpath(root), {}).read
      end

      assert_equal(IGNORED, config.to_h.slice(*IGNORED.keys))
    end
  end
end
