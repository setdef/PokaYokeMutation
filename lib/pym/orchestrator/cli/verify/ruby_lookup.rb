# frozen_string_literal: true

require "English"
require "open3"
require_relative("../../../shared_kernel/protocol/child_environment")
require_relative("../../../shared_kernel/verification/project/ruby")
require_relative("../../../shared_kernel/verification/project/ruby_error")
require_relative("../../../shared_kernel/verification/project/search_path")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class RubyLookup
          QUESTION = ["ruby", "--disable=gems", "-rrbconfig", "-e", "puts(RbConfig.ruby, RUBY_VERSION)"].freeze
          VERSION = /\A\d+\.\d+\.\d+\z/
          private_constant(:QUESTION, :VERSION)

          def initialize(root, search_path, capture: Open3.method(:capture3))
            @root = root
            @search_path = search_path
            @capture = capture
          end

          def call
            out, err, status = ask
            # The last two lines, because a version manager's program can write before the Ruby does.
            version, path = out.lines(chomp: true).reverse
            unless status.success? && path && version && VERSION.match?(version.b)
              raise(SharedKernel::Verification::Project::RubyError.no_answer(err))
            end

            SharedKernel::Verification::Project::Ruby.new(path:, version:)
          end

          private def ask
            # Without RubyGems, which costs most of a Ruby's start.
            @capture.call(environment, *QUESTION, chdir: @root)
          rescue Errno::ENOENT
            raise(SharedKernel::Verification::Project::RubyError.not_found)
          rescue SystemCallError
            raise(SharedKernel::Verification::Project::RubyError.no_answer($ERROR_INFO.to_s))
          end

          private def environment
            # RUBYOPT can load a file that the project's Ruby lacks, such as bundler/setup of a bundle that
            # isn't installed, which the project's processes report better.
            path = SharedKernel::Verification::Project::SearchPath.environment(@search_path)
            SharedKernel::Protocol::ChildEnvironment.with({ **path, RUBYOPT: nil }.transform_keys(&:to_s))
          end
        end
      end
    end
  end
end
