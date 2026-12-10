# frozen_string_literal: true

require_relative("../test_helper")
require "pym/project_process/test_runners/rspec_runner"
require_relative("rspec_environment")
require_relative("rspec_settings")
require_relative("testing")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("minitest_project")

# rspec-core defines describe on main and on Module when it loads, which
# would take the place of minitest/spec's Kernel#describe in the Minitest
# projects that this process loads too. RSpec's own way to take it away
# undefines it, which hides Kernel#describe as well, so the method goes.
require "rspec/core"
[TOPLEVEL_BINDING.receiver.singleton_class, Module].each { |owner| owner.remove_method(:describe) }

module PokaYokeMutation
  # Small RSpec projects for the RSpec adapter's tests, each written to a new
  # folder, as MinitestProject writes Minitest projects. Every project loaded
  # into this process stays loaded, so each one's groups have descriptions of
  # their own.
  module ::RSpecProject
    include MinitestProject

    # The start of a program that loads the adapter and makes an observer that
    # prints each event, one line each, for a process of its own.
    RSPEC_ADAPTER = ADAPTER.sub("minitest_runner", "rspec_runner")
    public_constant(:RSPEC_ADAPTER)

    def loaded(files)
      root = minitest_project(files)
      ProjectProcess::TestRunners::RSpecRunner.new(root, args: [File.join(root, "spec")]).tap(&:load_poka_yokes)
    end

    def id_of(runner, name)
      runner.load_poka_yokes.to_h { |poka_yoke| [poka_yoke.name, poka_yoke.id] }[name]
    end

    def run_named(runner, *names, bail: false)
      run_ids(runner, *names.map { |name| id_of(runner, name) }, bail:)
    end

    def run_in(root, program, environment = {}, gems: ["rspec-core"])
      settings = RSpecEnvironment.free(folder, environment)
      run_program("#{RSPEC_ADAPTER}\nDir.chdir(#{root.inspect})\n#{program}", settings, gems:)
    end

    def run_chosen(root, *ids)
      output, errors = run_in(root, <<~RUBY)
        module PokaYokeMutation
          begin
            ProjectProcess::TestRunners::RSpecRunner.new(Dir.pwd).run(#{ids.inspect}, bail: false, observer: Heard.new)
          rescue StandardError => error
            puts("raised \#{error.class}")
          end
        end
      RUBY
      [output.lines(chomp: true), errors.join]
    end
  end
end
