# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary"
require_relative "../../shared_kernel/generic/project_paths/boundary/path_containment"
require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "fault"
require_relative "params"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Configuration
        VERSION = "0.4.0"
        OUTSIDE = %(The configuration file "%<name>s" is outside the project's root. Name a file inside it.)
        private_constant(:VERSION, :OUTSIDE)

        attr_reader :root

        def initialize(root, options)
          @root = root
          @options = options
          @file = nil
        end

        def call(params)
          path = Params.new(params).text(:configFilePath)
          file = path && inside(path)
          read(file)
          @file = file
          { version: VERSION }
        end

        def read(file = @file)
          # Configure knows every language construct's name, so it loads Prism, which `pym serve
          # --help` never needs.
          require_relative("../configure")
          # A request runs part of the plan, so it gets no reporters, no stored results, and no
          # opened report: a partial verification mustn't replace a report or a stored result. It
          # always runs its red rabbits, because their results are what the editor asks for.
          Configure.call(options: @options, file:, root: @root).with(
            reporters: [],
            incremental: false,
            open_report: false,
            green_rabbit_test_only: false
          )
        end

        private def inside(path)
          whole = expanded(path)
          return whole if contained?(whole)

          raise(Fault.invalid_params(format(OUTSIDE, name: SharedKernel::Generic::ProjectPaths::FileName.shown(path))))
        end

        private def expanded(path)
          # Expanded here, so that a name that starts with ~ is the user's folder
          # when it is checked, as it would be when it is read.
          File.expand_path(path, @root)
        rescue ArgumentError
          raise(Fault.invalid_params(format(OUTSIDE, name: SharedKernel::Generic::ProjectPaths::FileName.shown(path))))
        end

        private def contained?(whole)
          return SharedKernel::Generic::ProjectPaths::Boundary.new(@root).contains?(whole) if File.exist?(whole)

          containment = SharedKernel::Generic::ProjectPaths::Boundary::PathContainment.new(File::FNM_SYSCASE.zero?)
          containment.inside?(whole, File.expand_path(@root))
        end

        # @dynamic root
      end
    end
  end
end
