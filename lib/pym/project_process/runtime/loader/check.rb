# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/cache/path_key"
require_relative "../templates"
require_relative "error"
require_relative "evaluation_watch"
require_relative "hook"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        class Check
          def initialize(table, served, iseq_class)
            @table = table
            @served = served
            @iseq_class = iseq_class
          end

          def call(features)
            # A file that loaded before the hook existed can't be served, so its
            # red rabbits can't be in the code that a poka-yoke runs, but the
            # project isn't at fault: the green rabbit test goes on, and the
            # plan makes those red rabbits Ignored.
            preloaded, unhooked = @table.unserved(features, @served).partition { |feature| @served.preloaded?(feature) }
            refuse_unless_hooked(unhooked)
            preloaded.filter_map { |feature| listed(feature) }
          end

          private def refuse_unless_hooked(unhooked)
            evaluated = EvaluationWatch.files
            raise(Error.new(unhooked, Hook.ahead(@iseq_class), evaluated)) unless unhooked.empty? && evaluated.empty?

            # A template that rendered from its text ran without its switches, as
            # a file that loaded without the hook did.
            Templates::CACHED.check
          end

          private def listed(feature)
            # Ruby lists a file under its real path, and the table under the paths
            # it was given, and each file has a file of its own in the cache.
            cached = @table.file(SharedKernel::Protocol::Cache::PathKey.real(feature) || feature)
            @table.paths.find { |path| @table.file(path) == cached }
          end
        end
      end
    end
  end
end
