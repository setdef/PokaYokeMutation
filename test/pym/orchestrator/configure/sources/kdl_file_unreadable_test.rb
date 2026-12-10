# frozen_string_literal: true

require_relative("../../../../test_helper")
require "minitest/mock"
require_relative("../../../../support/config_files")
require "pym/orchestrator/configure/sources/kdl_file"

module PokaYokeMutation
  # Checks what the adapter for KDL files says when the system refuses it a
  # file. The test stubs File.read for the whole process, so it doesn't run in
  # parallel with others.
  class KdlFileUnreadableTest < Minitest::Test
    include ConfigFiles

    def test_says_what_it_could_not_read_when_the_system_refuses_the_file
      in_file("andon 50\n") do |path|
        source = Orchestrator::Configure::Sources::KdlFile.new(path, label: "config.kdl")
        error = File.stub(:read, -> (*, **) { raise(Errno::EACCES) }) do
          assert_raises(Orchestrator::Configure::Error) { source.read }
        end

        assert_equal("Can't read config.kdl: Permission denied", error.message)
      end
    end
  end
end
