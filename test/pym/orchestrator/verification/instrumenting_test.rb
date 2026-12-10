# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/language_constructs/source_code/unparsable"
require "pym/orchestrator/log"
require "pym/orchestrator/verification/instrumenting"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # The stage that instruments the project's files parses them as the project's
  # Ruby parses them, whichever Ruby runs the stage.
  class VerificationInstrumentingTest < Minitest::Test
    Project = SharedKernel::Verification::Project
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    private_constant(:Project, :ProjectRuby)

    parallelize_me!

    # An assignment to an index with a keyword argument parses as Ruby 3.3 and
    # not as Ruby 3.4 or later.
    SOURCE = "a[k: 1] = 2\n"
    private_constant(:SOURCE)

    def instrumented(ruby_version)
      Dir.mktmpdir("pym-instrumenting-") do |root|
        FileUtils.mkdir_p(File.join(root, "lib"))
        File.write(File.join(root, "lib/index.rb"), SOURCE)
        project = Project.new(root:, ruby: ProjectRuby.new(path: "/opt/ruby", version: ruby_version))
        config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1)
        Orchestrator::Verification::Instrumenting.new(project, config, Orchestrator::Log.new(StringIO.new)).call
      end
    end

    def test_the_files_are_parsed_with_the_syntax_of_the_projects_ruby
      instrumented("3.3.7")
      error = assert_raises(Orchestrator::LanguageConstructs::SourceCode::Unparsable) { instrumented("3.4.1") }

      assert_includes(error.message, "pym can't parse lib/index.rb as Ruby 3.4.1: ")
    end
  end
end
