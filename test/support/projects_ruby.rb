# frozen_string_literal: true

require_relative("../test_helper")
require_relative("ruby_fiddle")
require "bundler"
require "concurrent/delay"
require "json"
require "open3"
require "pym/shared_kernel/verification/project/ruby"
require "rbconfig"

module PokaYokeMutation
  # The Ruby that the tests' projects run on, and the suite's bundle as each
  # Ruby that the tests start installed it. The suite and the `pym` that it
  # starts run on the Ruby of pym's Fledge app. `pym` starts a project's
  # processes on the Ruby that PYM_PROJECT_RUBY and PYM_PROJECT_RUBY_VERSION
  # name (see SharedKernel::Verification::Project::Ruby). mise.toml sets them,
  # and the suite refuses to run without them, because `pym` would then find a
  # Ruby that the suite doesn't know. What a user runs in a project, such as
  # `bundle exec pym` or `gem install`, runs on the projects' Ruby too.
  #
  # A gem with a compiled extension loads only into the Ruby that compiled
  # it, so each Ruby gets the folders of its own install of the bundle.
  # `rake bundle:projects` installs the bundle for the projects' Ruby into the
  # suite's BUNDLE_PATH, where Bundler keeps each Ruby's gems apart.
  module ::ProjectsRuby
    ROOT = File.expand_path("../..", __dir__)
    # What a Ruby says, as JSON, about the bundle as it installed it.
    ASK = <<~RUBY
      require "bundler/setup"
      require "json"
      require "pym/namespace"
      require "./test/support/ruby_fiddle"
      module PokaYokeMutation
        print(JSON.generate(
          ruby: RbConfig.ruby,
          version: RUBY_VERSION,
          revision: RUBY_REVISION,
          folders: Gem.loaded_specs.transform_values(&:full_require_paths),
          fiddle: Gem.win_platform? ? RubyFiddle.require_paths : [],
          gem_home: Gem.dir,
          gem_path: [Gem.default_dir, *Gem.path].uniq,
          bundle: Gem.bin_path("bundler", "bundle"),
          gem: %w[gem gem.cmd]
            .map { |name| File.join(RbConfig::CONFIG["bindir"], name) }
            .find { |path| File.file?(path) }
        ))
      end
    RUBY
    private_constant(:ASK, :ROOT)

    # The bundle as one Ruby installed it: the folders that each gem loads its
    # files from, Fiddle's on Windows, where RubyGems looks for gems, and the
    # programs of Bundler and RubyGems. A Ruby built from Ruby's source on
    # Windows, as Outfit's is, installs RubyGems' program only as gem.cmd,
    # which Ruby runs as a Ruby file too, and RubyInstaller's as gem.
    Installation = Data.define(:ruby, :version, :revision, :folders, :fiddle, :gem_home, :gem_path, :bundle, :gem) do
      # The folders of the gems in +names+, in order.
      def require_paths(names)
        [*names.flat_map { |name| folders.fetch(name, []) }, *fiddle]
      end

      def bundle_command(*words)
        [ruby, bundle, *words]
      end

      def gem_command(*words)
        [ruby, gem, *words]
      end

      def search_path
        gem_path.join(File::PATH_SEPARATOR)
      end
    end

    SUITE = Installation.new(
      ruby: RbConfig.ruby,
      version: RUBY_VERSION,
      revision: RUBY_REVISION,
      folders: Gem.loaded_specs.transform_values(&:full_require_paths),
      fiddle: Gem.win_platform? ? RubyFiddle.require_paths : [],
      gem_home: Gem.dir,
      gem_path: [Gem.default_dir, *Gem.path].uniq,
      bundle: Gem.bin_path("bundler", "bundle"),
      gem: %w[gem gem.cmd]
        .map { |name| File.join(RbConfig::CONFIG["bindir"], name) }
        .find { |path| File.file?(path) }
    )
    public_constant(:SUITE)

    # The projects' Ruby can't set up the suite's bundle.
    class Uninstalled < StandardError
    end

    # The variables don't name the projects' Ruby.
    class Unnamed < StandardError
    end

    PROGRAM = SharedKernel::Verification::Project::Ruby.of(ENV)&.path ||
      raise(Unnamed, "Run the tests with `mise x --`, which sets PYM_PROJECT_RUBY and PYM_PROJECT_RUBY_VERSION.")

    # Asked once for the whole suite, outside the suite's bundle, whose
    # variables would load the suite's Ruby's Bundler and gems.
    ASKED = Concurrent::Delay.new do
      next SUITE unless ProjectsRuby.other?

      environment = ProjectsRuby.outside_the_suites_bundle
      out, err, status = Open3.capture3(environment, PROGRAM, "-I", File.join(ROOT, "lib"), "-e", ASK, chdir: ROOT)
      unless status.success?
        raise(Uninstalled, "#{PROGRAM} can't set up the bundle, which `rake bundle:projects` installs:\n#{err}")
      end

      # The keys of +folders+ are gems' names, which stay strings.
      Installation.new(**JSON.parse(out).transform_keys(&:to_sym))
    end
    private_constant(:ASKED, :PROGRAM, :Installation, :Uninstalled, :Unnamed)

    # The variables of a process of the projects' Ruby that sets up the suite's
    # Gemfile, which `rake bundle:projects` installed for that Ruby,
    # gemfiles/prism_1_7.gemfile among them: +original+, the variables from
    # before the suite's Bundler loaded, and every other variable of
    # +current+ unset. A spawn adds the variables that it is given to those
    # that the process inherits, so a variable that the suite's Bundler set,
    # such as the BUNDLER_SETUP that RubyGems requires, would reach that Ruby
    # if it weren't unset here. A spawn takes only names as strings, and nil
    # unsets a variable.
    def self.outside_the_suites_bundle(current = ENV.to_h, original = Bundler.original_env)
      own = { BUNDLE_GEMFILE: Bundler.default_gemfile.to_s, RUBYOPT: nil, RUBYLIB: nil, GEM_HOME: nil, GEM_PATH: nil }
      unset = current.transform_values { nil }
      unset.merge(original, own.transform_keys(&:to_s))
    end

    # Whether the projects run on another Ruby than the suite's.
    def self.other?
      !File.identical?(PROGRAM, RbConfig.ruby)
    end

    # The bundle as the projects' Ruby installed it.
    def self.gems
      ASKED.value!
    end

    # The projects' Ruby with the library on its load path, as a project's
    # bundle runs `pym` from a Gemfile that names the working copy.
    def self.with_library
      [gems.ruby, "-I", File.join(ROOT, "lib")]
    end
  end
end
