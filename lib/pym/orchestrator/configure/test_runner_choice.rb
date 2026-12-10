# frozen_string_literal: true

require_relative("error")

module PokaYokeMutation
  module Orchestrator
    class Configure
      class TestRunnerChoice
        RUNNERS = { test: "minitest", spec: "rspec" }.freeze
        SET_IT = ' Set test-runner to "minitest" or "rspec", in the configuration file or with --test-runner.'
        public_constant(:SET_IT)
        private_constant(:RUNNERS)

        def initialize(root, remedy: SET_IT)
          @root = root
          @remedy = remedy
        end

        def name
          decided || raise(Error, cannot_choose)
        end

        def decided
          found.one? ? found.each_value.first.to_s : nil
        end

        private def found
          RUNNERS.select { |folder, _runner| File.directory?(File.join(@root, folder.to_s)) }
        end

        private def cannot_choose
          folders = found.empty? ? "neither a test/ nor a spec/ folder" : "both a test/ and a spec/ folder"
          "pym can't tell which test runner to use, because the project has #{folders}.#{@remedy}"
        end
      end
    end
  end
end
