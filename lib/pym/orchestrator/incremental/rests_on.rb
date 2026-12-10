# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module RestsOn
        BY_RUNNER = { rspec: :examples, minitest: :classes }.transform_keys(&:to_s).freeze
        GROUP_FILE = %r{\A\./(.+)\[[\d:]*\]\z}m
        private_constant(:BY_RUNNER, :GROUP_FILE)

        def self.of(test_runner, poka_yokes)
          public_send(BY_RUNNER[test_runner] || :classes, poka_yokes)
        end

        def self.examples(poka_yokes)
          poka_yokes.to_h { |poka_yoke| example(poka_yoke) }
        end

        def self.classes(poka_yokes)
          by_class = poka_yokes.group_by { |poka_yoke| class_name(poka_yoke) }
          pairs = by_class.values.flat_map { |members| shared(members) }
          pairs.to_h
        end

        def self.class_name(poka_yoke)
          # A class name, a method name, and a file name can each hold a #, as
          # describe("Cart#total"), it("adds #tax"), and a file named a#tax.rb do, so only the known
          # end of the ID is cut.
          id = poka_yoke.id
          method = "##{poka_yoke.name}"
          shown = SharedKernel::Generic::ProjectPaths::FileName.shown(poka_yoke.file.to_s)
          id = id.delete_suffix(" [#{shown}]") unless id.end_with?(method)
          id.delete_suffix(method)
        end

        def self.example(poka_yoke)
          id = poka_yoke.id
          files = [poka_yoke.file, id[GROUP_FILE, 1]].compact
          files.uniq!
          [id, files]
        end

        def self.shared(members)
          files = members.filter_map(&:file)
          files.uniq!
          members.map { |poka_yoke| [poka_yoke.id, files] }
        end
        private_class_method(:class_name, :example, :shared)
      end
    end
  end
end
