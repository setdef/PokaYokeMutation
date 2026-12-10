# frozen_string_literal: true

require "rbconfig"
require_relative("../../../../shared_kernel/protocol/child_environment")
require_relative "../error"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          module WorkerCommand
            WORKER = File.expand_path("../../../../parse_worker", File.dirname(__FILE__))
            SERVE = "module PokaYokeMutation; ParseWorker.serve(ARGV); end"
            UNKNOWN = "This process has no Prism on its load path, so a parse worker couldn't load the one it uses."
            private_constant(:SERVE, :UNKNOWN, :WORKER)

            def self.build(syntax, load_path = resolving, loaded = $LOADED_FEATURES)
              # RubyGems and the bundle's setup, which RUBYOPT holds under bundle
              # exec, cost most of a start, on Windows most of all. A folder
              # on the load path wins over any gem, so the worker loads the Prism
              # that this process loaded, whichever other versions RubyGems finds.
              folders = [library(load_path), *extension(load_path, loaded)].flat_map { |folder| ["-I", folder] }
              # The worker runs this process's Ruby, because the Prism it loads may
              # hold a library compiled for that Ruby, and parses with the syntax
              # it is given, which is the project's Ruby's.
              ruby = [RbConfig.ruby, "--disable=gems,rubyopt", *folders, "-r", WORKER, "-e", SERVE, "--", *syntax.words]
              [SharedKernel::Protocol::ChildEnvironment.with, *ruby]
            end

            def self.library(load_path)
              path = load_path.resolve_feature_path("prism")&.last or raise(Error, UNKNOWN)
              File.dirname(path)
            end

            def self.extension(load_path, loaded)
              # A Prism built when it was installed keeps its compiled library in a
              # folder of its own. A precompiled one loads its library from beside
              # its code, which needs no folder.
              path = load_path.resolve_feature_path("prism/prism")&.last
              (path && loaded.include?(path)) ? [File.dirname(path, 2)] : []
            end

            def self.resolving
              # Ruby gives $LOAD_PATH a method of its own that resolves a feature.
              _ = $LOAD_PATH
            end
            private_class_method(:library, :extension, :resolving)
          end
        end
      end
    end
  end
end
