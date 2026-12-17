# frozen_string_literal: true

require_relative("shared_kernel/generic/processes/job")
require_relative("shared_kernel/verification/project/ruby")
require_relative("shared_kernel/verification/project/search_path")

module PokaYokeMutation
  class Launcher
    module KillsWithIt
      def self.for_this_process
        # On Windows the launcher may run inside a bundle that doesn't hold
        # Fiddle, which Ruby 4.0 installs as a bundled gem.
        require_relative("launcher/ruby_fiddle")
        RubyFiddle.load
        SharedKernel::Generic::Processes::Job::KillOnClose.for_this_process
      end
    end

    JOBS = { true => KillsWithIt, false => SharedKernel::Generic::Processes::Job::Unneeded }.freeze
    public_constant(:JOBS)

    def initialize(app, job: JOBS[Gem.win_platform?].for_this_process, process: Kernel)
      @app = app
      @job = job
      @process = process
    end

    def call(argv)
      @job.join
      # This Ruby is the one that RubyGems' script for the executable or bundle exec chose, so the
      # project's gems are installed for it. The app's own launcher puts the app's Ruby first on the
      # PATH, so the PATH that this process started with goes in a variable of its own.
      project = SharedKernel::Verification::Project
      @process.exec(project::Ruby.running.environment.merge(project::SearchPath.running), *@app, *argv)
    end
  end
end
