# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "namespace"

require_relative "project_process/bundle"

module PokaYokeMutation
  module ProjectProcess
    BUNDLE_FAILURE = Bundle.set_up
    public_constant(:BUNDLE_FAILURE)

    # The runtime comes after the bundle's setup, so that it loads inside the
    # bundle, or outside any when the setup failed. With PYM_ACTIVE_RED_RABBIT
    # set, it makes that red rabbit active before any of the project's code
    # loads.
    require_relative "project_process/runtime"
    require_relative "project_process/test_runners"
    require_relative "project_process/words"

    MODES = {
      # A process runs one mode, and on Windows each file that Ruby
      # requires costs about half a millisecond of every start, so each
      # mode's code loads only when its mode is looked up.
      ahead: lambda {
        require_relative("project_process/ahead")
        Ahead
      },
      "fork-parent": lambda {
        require_relative("project_process/fork_parent")
        ForkParent
      },
      fresh: lambda {
        require_relative("project_process/fresh")
        Fresh
      },
    }.transform_keys(&:to_s).freeze
    public_constant(:MODES)

    def self.main(argv = ARGV, loader = Runtime::Loader, modes = MODES)
      # Every argument leaves ARGV before the project's code loads, so
      # Minitest, which parses ARGV as its options, never sees one.
      words = Words.take(argv)
      # A raise before the mode's finisher takes over ends the process normally, with the backtrace
      # that exit! would lose, and no at_exit block of the project's runs, because none of its code
      # has loaded. The mode's code loads here, while the work is built and before the hook, as the
      # rest of the gem's code does, so that none of it comes through the hook.
      work = words.build(modes, Dir.pwd, BUNDLE_FAILURE)
      load_through(loader, words.directory.to_s)
      work.call
    end

    def self.load_through(loader, directory)
      loader.install(directory)
      loader.hook(directory)
      loader.watch
    end
    private_class_method(:load_through)
  end
end
