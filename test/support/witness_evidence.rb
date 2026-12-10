# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/incremental/observed"
require "pym/orchestrator/incremental/witness"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "tmpdir"

module PokaYokeMutation
  # What the tests of a witness share: a project in a folder of its own, and
  # the evidence of a run of it with the changes that a test gives, parsed with
  # the parser that `@parser` names. A test class that includes it also
  # includes SampleValues.
  module ::WitnessEvidence
    Project = SharedKernel::Verification::Project
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    private_constant(:Project, :ProjectRuby)

    def setup
      @root = Dir.mktmpdir("pym-evidence-")
      @parser = "Prism 2.1.0"
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def config(**)
      Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 2, **)
    end

    def texts(text = "TOTAL = 1\n", name: "lib/cart.rb")
      { name => text }
    end

    def evidence(
      options: {},
      texts: self.texts,
      found: green_rabbit_test_result,
      ruby: "4.0.10",
      ruby_path: "/usr/bin/ruby"
    )
      project = Project.new(root: @root, ruby: ProjectRuby.new(path: ruby_path, version: ruby))
      observed = Orchestrator::Incremental::Observed.new(texts:, green_rabbit_test: found)
      Orchestrator::Incremental::Witness.new(config(**options), project, observed, parser: @parser).evidence
    end

    def change(**)
      evidence(**).change_since(evidence)
    end
  end
end
