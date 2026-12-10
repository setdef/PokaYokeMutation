# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/test_runner_recipe"
require_relative "framework_release"
require_relative "minitest_runner/catalog"
require_relative "root"
require_relative "sequence"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        FILES = ["test/**/test_*.rb", "test/**/*_test.rb"].freeze
        LIBS = %w[lib test .].freeze
        public_constant(:FILES, :LIBS)

        def initialize(
          root,
          helper: SharedKernel::Protocol::TestRunnerRecipe::MINITEST_HELPER,
          files: FILES,
          libs: LIBS
        )
          @root = Root.new(root)
          @helper = helper
          @files = files
          @libs = libs
        end

        def load_poka_yokes
          catalog.poka_yokes
        end

        def loaded_files
          []
        end

        def run(poka_yoke_ids, bail:, observer:)
          Sequence.run(catalog.runnable_methods(poka_yoke_ids), bail:, observer:)
        end

        private def catalog
          @catalog ||= load_catalog
        end

        private def load_catalog
          load_files
          return Catalog.new([], @root) unless Catalog.loaded?

          FrameworkRelease.minitest.check(::Minitest::VERSION)
          Catalog.take(@root)
        end

        private def load_files
          $LOAD_PATH.unshift(*(@libs.map { |lib| @root.expand(lib) } - $LOAD_PATH))
          paths.each { |path| require(path) }
        end

        private def paths
          (helper + @root.files(@files)).uniq
        end

        private def helper
          path = @root.expand(@helper)
          # A link that leads to nothing is no file, but it is where the helper
          # should be, so the check refuses it by name.
          (File.file?(path) || File.symlink?(path)) ? @root.keep_helper_inside([path]) : []
        end
      end
    end
  end
end
