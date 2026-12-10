# frozen_string_literal: true

require_relative "../../../shared_kernel/verification/red_rabbit"
require_relative "ignored"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Candidate < Data.define(:construct_errors, :site, :edit, :reason)
          def self.at(construct_errors, node, ancestors)
            construct_errors.edits(node, ancestors).map { |edit| new(construct_errors:, site: node, edit:) }
          end

          def self.in_order(candidates)
            # A site's start is its node's, which differs from the edit's when the
            # edit covers only a keyword. The index keeps the order the walk found
            # the edits in, outer node first, for sites that start together.
            candidates.sort_by.with_index { |candidate, index| [candidate.site.location.start_offset, index] }
          end

          def initialize(reason: nil, **)
            super
          end

          def line
            site.location.start_line
          end

          def construct_name
            construct_errors.name
          end

          def live?
            !reason
          end

          def ignored(file, id)
            Ignored.new(red_rabbit: red_rabbit(file, id), reason:)
          end

          def ignored_because(reason)
            with(reason:)
          end

          def red_rabbit(file, id)
            SharedKernel::Verification::RedRabbit.new(id:, file:, construct_name:, **edit.to_h)
          end

          # @dynamic construct_errors, site, edit, reason
        end
      end
    end
  end
end
