# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class Index
        def initialize
          @runnables = {}
        end

        def add(runnable)
          @runnables[runnable.poka_yoke.id] = runnable
        end

        def runnable(id)
          @runnables.fetch(id, nil)
        end

        def poka_yokes
          @runnables.each_value.map(&:poka_yoke)
        end

        def chosen(ids)
          ids.map { |id| @runnables.fetch(id) { raise(ArgumentError, "No poka-yoke has the ID #{id.inspect}.") } }
        end
      end
    end
  end
end
