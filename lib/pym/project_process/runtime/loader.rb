# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/cache"
require_relative "../../shared_kernel/protocol/cache/lookup_table"
require_relative "../../shared_kernel/protocol/cache/path_key"
require_relative "loader/check"
require_relative "loader/evaluation_watch"
require_relative "loader/hook"
require_relative "loader/keep_ahead"
require_relative "loader/served"
require_relative "templates"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        CACHE = Ractor.make_shareable(SharedKernel::Protocol::Cache::LookupTable.of({}, nil))
        SERVED = Served.new
        public_constant(:CACHE, :SERVED)

        def self.install(directory, iseq_class = RubyVM::InstructionSequence, separator = File::ALT_SEPARATOR)
          use(SharedKernel::Protocol::Cache.read(directory, separator))
          target = iseq_class.singleton_class
          target.prepend(Hook.copy)
          target.singleton_class.prepend(KeepAhead)
          nil
        end

        def self.hook(directory, hooks = Templates)
          # With no template, nothing is installed, so no library's methods change.
          hooks.start(directory)
          hooks.install if hooks.any?
          nil
        end

        def self.watch(trace = EvaluationWatch::TRACE, holder = ::PokaYokeMutation::Active)
          EvaluationWatch.watch(trace, holder)
        end

        def self.serve(path, ractor = Ractor.current)
          file = CACHE.file(path)
          return unless file

          # The real path is the absolute path, as Ruby shows it for a file it
          # compiles itself, so __dir__ and each frame's absolute_path match.
          # A file found by its base name has it resolved a second time here:
          # passing the lookup's on would make LookupTable#file return it too,
          # for a fallback that few loads take. A file with no real path gives
          # nil, and then Ruby shows the file name as the absolute path.
          iseq = RubyVM::InstructionSequence.compile(
            SharedKernel::Protocol::Cache.text(file),
            path,
            SharedKernel::Protocol::Cache::PathKey.real(SharedKernel::Protocol::Cache::PathKey.located(path))
          )
          # Ruby 4.0 runs a load in another Ractor, and this hook with it, in
          # that Ractor, which can't reach SERVED. Nothing is lost, because a
          # load adds nothing to $LOADED_FEATURES, which is all the loading
          # check reads. A require there runs in the main Ractor, and so does a
          # load on Ruby 4.1. What SERVED records is the path as Ruby gave it,
          # because Ruby records a loaded file in $LOADED_FEATURES under that
          # path, and one file can come under two.
          SERVED.add(CACHE.key(path)) if ractor.equal?(Ractor.main)
          iseq
        end

        def self.check(features = $LOADED_FEATURES, iseq_class = RubyVM::InstructionSequence)
          Check.new(CACHE, SERVED, iseq_class).call(features)
        end

        def self.loaded(features = $LOADED_FEATURES)
          features.dup
        end

        def self.use(cache)
          # A file served from an earlier cache says nothing about this one,
          # so the record starts again. Removing a constant before setting it
          # again keeps Ruby from warning that it is already initialized.
          remove_const(:CACHE)
          remove_const(:SERVED)
          # A project process sets up the project's bundle before it installs
          # the hook, so a file that the Gemfile or a gemspec requires has
          # loaded already, and the hook can never serve it.
          const_set(:SERVED, Served.new($LOADED_FEATURES))
          EvaluationWatch.start(cache.paths)
          const_set(:CACHE, cache)
        end
        private_class_method(:use)
      end
    end
  end
end
