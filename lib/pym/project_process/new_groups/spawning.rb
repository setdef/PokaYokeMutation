# frozen_string_literal: true

require_relative "../spawn_call"

module PokaYokeMutation
  module ProjectProcess
    class NewGroups
      class Spawning < Module
        def initialize(groups, visibility = :public)
          super()
          # Steep can't type a block's super with arguments.
          # steep:ignore:start
          define_method(:spawn) do |*arguments, **options|
            pid = super(*arguments, **options)
            groups.started(SpawnCall.new(arguments, options), pid)
            pid
          end
          # steep:ignore:end
          __send__(visibility, :spawn)
        end
      end
    end
  end
end
