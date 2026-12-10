# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/cache"
require_relative "../../../shared_kernel/protocol/cache/lookup_table"
require_relative "lookup"
require_relative "record"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Cached
          SWITCH = "::PokaYokeMutation::Active"
          public_constant(:SWITCH)

          def self.none
            new(SharedKernel::Protocol::Cache::LookupTable.of({}, nil))
          end

          def initialize(table, cache = SharedKernel::Protocol::Cache, record = Record.new)
            @table = table
            @cache = cache
            @record = record
            @lookup = Lookup.new(table, cache)
          end

          def any?
            !@table.paths.empty?
          end

          def text(given, path, way)
            matches = @lookup.matches(given, path)
            # Two templates with the same text can't be told apart without a
            # path, and serving either would make the poka-yokes that render the
            # other controls of its red rabbits.
            @record.shared(matches.map { |match| listed(match.file) }, way)
            matches.first.text(given, @cache) if matches.one?
          end

          def compiled(script, path, where)
            file = @table.file(path)
            @record.unswitched(listed(file), where) if file && unswitched?(script, file)
            nil
          end

          def unswitched
            @record.compiles
          end

          def shared
            @record.texts
          end

          def check
            @record.check
          end

          private def unswitched?(script, file)
            # A template with no switch compiles to the same code either way.
            !script.include?(SWITCH) && @cache.text(file).include?(SWITCH)
          end

          private def listed(file)
            # Each template has a file of its own in the cache.
            @table.paths.find { |path| @table.file(path) == file } || file
          end
        end
      end
    end
  end
end
