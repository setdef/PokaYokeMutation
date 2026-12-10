# frozen_string_literal: true

require_relative("../test_helper")
require_relative("projects_ruby")
require "concurrent/delay"
require "concurrent/map"
require "digest"
require "fileutils"
require "tmpdir"

module PokaYokeMutation
  # The folders of gems at the versions that this process's bundle locks. Ruby
  # loads a file from a folder on its load path before RubyGems looks for a
  # gem, so a process that runs without Bundler, with these on its load path,
  # gets those versions, where RubyGems would take the newest it finds.
  module ::LockedGems
    # The program that every Ruby process that the suite starts requires
    # through RUBYOPT, after the files that its command line requires, when
    # the projects run on another Ruby than the suite's (see ProjectsRuby).
    # One environment reaches the processes of both Rubies in a run of `pym`,
    # and its RUBYLIB holds the suite's folders, whose compiled extensions
    # load only into the suite's Ruby. So in a process of the projects' Ruby,
    # the program puts that Ruby's folders in their place on the load path,
    # and that Ruby's gem folders in place of the suite's in GEM_HOME and
    # GEM_PATH, which the suite's `bundle exec` set. A process of the suite's
    # Ruby keeps everything as it was. RUBYOPT has the program's name, which
    # Ruby finds in the first folder of RUBYLIB, as the heartbeat's (see
    # Heartbeat). The program doesn't load a file, because it runs in
    # processes that start without RubyGems too, and some tests check which
    # files a process loads.
    NAME = "pym_test_projects_ruby"
    PROGRAM = <<~RUBY
      if RUBY_REVISION == %<revision>p
        suite = %<suite>p
        ours = ->(folder) { suite.include?(File.expand_path(folder)) }
        at = $LOAD_PATH.index(&ours) || $LOAD_PATH.size
        $LOAD_PATH.reject!(&ours)
        $LOAD_PATH.insert([at, $LOAD_PATH.size].min, *%<folders>p)
        gems = %<suite_gems>p
        home = ENV["GEM_HOME"]
        ENV["GEM_HOME"] = %<gem_home>p if home && gems.include?(File.expand_path(home))
        path = ENV["GEM_PATH"]
        if path
          kept = path.split(File::PATH_SEPARATOR).reject { |folder| gems.include?(File.expand_path(folder)) }
          ENV["GEM_PATH"] = (kept + %<gem_path>p).uniq.join(File::PATH_SEPARATOR)
        end
        Gem.clear_paths if defined?(Gem.clear_paths)
      end
    RUBY
    # The folder of the program for each set of gems, written once for the
    # whole suite and deleted when it ends.
    FOLDERS = Concurrent::Map.new
    # The gems with a compiled extension that pym's runtime loads in a
    # project's process before the program above runs: Ruby runs the -r of a
    # command line, which starts the runtime there, before the -r of RUBYOPT.
    # When the projects run on another Ruby, their folders stay out of
    # RUBYLIB, so that each Ruby loads its own, and the program adds the
    # projects' Ruby's folders of them after its own start.
    EARLY = %w[json].freeze
    private_constant(:NAME, :PROGRAM, :FOLDERS, :EARLY)

    def self.paths(names)
      specs(names).flat_map(&:full_require_paths)
    end

    def self.specs(names)
      specs = []
      pending = names.map { |name| Gem.loaded_specs[name] }
      until pending.empty?
        spec = pending.shift
        next if specs.include?(spec)

        specs << spec
        pending.concat(spec.runtime_dependencies.filter_map { |dependency| Gem.loaded_specs[dependency.name] })
      end
      specs
    end

    # The gems of the orchestrator, which pym's Fledge app holds, and of the
    # projects' processes, Minitest and RSpec.
    def self.needed
      %w[prism refract regexp_parser ferro-usage_lib ferro-kdl minitest rspec-core]
    end

    # The environment variables that give a Ruby process the gems in +names+ at
    # the versions that the bundle locks, without the setup of the whole
    # bundle. `bundle exec` has every Ruby process set up the bundle, through
    # RUBYOPT and through the BUNDLER_SETUP that RubyGems reads, and on a busy
    # Windows machine the setup took most of the time that each process took
    # to start. The Gemfile goes too, so that no process sets up the
    # bundle on its own: a process that starts in a project's folder finds the
    # project's Gemfile or none. A spawn takes only names as strings, and nil
    # unsets a variable.
    def self.environment(names = needed)
      # On Windows the orchestrator's Fiddle is Ruby's own (see test_helper).
      found = specs(names).map(&:name)
      folders = ProjectsRuby::SUITE.require_paths(ProjectsRuby.other? ? found - EARLY : found)
      own = ProjectsRuby.other? ? { RUBYOPT: "-r#{NAME}", RUBYLIB: [switch(names), *folders] } : { RUBYLIB: folders }
      { **outside_the_bundle, **own, RUBYLIB: own[:RUBYLIB].join(File::PATH_SEPARATOR) }.transform_keys(&:to_s)
    end

    # The folder of the program that switches a process of the projects' Ruby
    # to that Ruby's folders of the gems in +names+.
    def self.switch(names)
      key = names.sort
      key.uniq!
      FOLDERS.compute_if_absent(key) do
        folder = File.join(root, Digest::SHA256.hexdigest(key.join("\n")))
        FileUtils.mkdir_p(folder)
        File.write(File.join(folder, "#{NAME}.rb"), program(key))
        folder
      end
    end

    def self.program(names)
      found = specs(names).map(&:name)
      format(PROGRAM, **projects_values(found), **suite_values(found))
    end

    # What the program knows of the projects' Ruby: which Ruby it is, and its
    # folders of the gems in +found+ and of every gem.
    def self.projects_values(found)
      own = ProjectsRuby.gems
      { revision: own.revision, folders: own.require_paths(found), gem_home: own.gem_home, gem_path: own.gem_path }
    end

    # The suite's folders that the program takes away, as it compares them.
    def self.suite_values(found)
      suite = ProjectsRuby::SUITE
      { suite: expanded(suite.require_paths(found)), suite_gems: expanded([suite.gem_home, *suite.gem_path]) }
    end

    def self.expanded(folders)
      folders.map { |folder| File.expand_path(folder) }
    end

    # The folder that holds the programs, made when the first is written.
    ROOT = Concurrent::Delay.new do
      Dir.mktmpdir("pym-projects-ruby-").tap do |folder|
        Minitest.after_run { FileUtils.remove_entry(folder, true) }
      end
    end
    private_constant(:ROOT)

    def self.root
      ROOT.value!
    end

    # The variables that have a Ruby process set up the bundle, unset, for a
    # process that needs no gem, or that finds its gems another way.
    def self.outside_the_bundle
      { RUBYOPT: nil, BUNDLER_SETUP: nil, BUNDLE_GEMFILE: nil, BUNDLE_LOCKFILE: nil }
    end

    # A command that gives a RUBYLIB of its own gets no RUBYOPT from
    # +variables+, whose program is in the RUBYLIB that the command replaces.
    def self.unbundled(command, variables = environment)
      given, *program = command.first.is_a?(Hash) ? command : [{}, *command]
      variables = variables.merge({ RUBYOPT: nil }.transform_keys(&:to_s)) if given.key?("RUBYLIB")
      [variables.merge(given), *program]
    end
  end
end
