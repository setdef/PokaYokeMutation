# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/project_process/test_runners/minitest_runner"
require_relative("testing")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("loader_project")

module PokaYokeMutation
  # Small Minitest projects for the Minitest adapter's tests, each written to a
  # new folder. Every .rb file under test/ is one of this suite's own files, so
  # the projects are written from strings instead of kept there.
  module ::MinitestProject
    include LoaderProject

    # The start of a program that loads the adapter and makes an observer that
    # prints each event, one line each, for a process of its own.
    ADAPTER = <<~RUBY
      require "pym/project_process/test_runners/minitest_runner"

      class Heard
        def poka_yoke_started(test) = puts("started \#{test.id}")
        def poka_yoke_finished(result) = puts("finished \#{result.poka_yoke.id} \#{result.status}")
      end
    RUBY
    public_constant(:ADAPTER)

    def minitest_project(files)
      root = folder
      files.each do |path, source|
        file = File.join(root, path.to_s)
        FileUtils.mkdir_p(File.dirname(file))
        File.write(file, source)
      end
      root
    end

    def loaded(files, **)
      ProjectProcess::TestRunners::MinitestRunner.new(minitest_project(files), **).tap(&:load_poka_yokes)
    end

    def run_ids(runner, *ids, bail: false)
      runner.run(ids, bail:, observer: Testing::Observer.new)
    end

    def listed(runner, id)
      runner.load_poka_yokes.find { |poka_yoke| poka_yoke.id == id }
    end
  end
end
