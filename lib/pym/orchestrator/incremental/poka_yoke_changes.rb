# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class PokaYokeChanges
        def initialize(now, earlier)
          @now = now
          @earlier = earlier
          mine = now.files
          theirs = earlier.files
          changed = (mine.keys | theirs.keys).reject { |file| mine[file] == theirs[file] }
          @files = changed.to_set
        end

        def none?
          @files.empty?
        end

        def alike_elsewhere?
          elsewhere(@now) == elsewhere(@earlier)
        end

        def reach?(poka_yoke_ids)
          poka_yoke_ids.any? { |id| changed_poka_yokes.include?(Suite.key(id)) }
        end

        private def elsewhere(suite)
          suite.poka_yokes.reject { |_id, _found, *files| changed?(files) }
        end

        private def changed_poka_yokes
          @changed_poka_yokes ||= in_changed_files([*@now.poka_yokes, *@earlier.poka_yokes])
        end

        private def in_changed_files(poka_yokes)
          ids = poka_yokes.filter_map { |id, _found, *files| id if changed?(files) }
          ids.to_set
        end

        private def changed?(files)
          files.any? { |file| @files.include?(file) }
        end
      end
    end
  end
end
