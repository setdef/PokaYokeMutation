# frozen_string_literal: true

require_relative "../spawn_call"

module PokaYokeMutation
  module ProjectProcess
    class NewGroups
      class Opening < Module
        def initialize(groups)
          super()
          # As in Spawning.
          # steep:ignore:start
          define_method(:popen) do |*arguments, **options, &block|
            call = SpawnCall.new(arguments, options)
            next groups.opened(call, super(*arguments, **options)) unless block

            super(*arguments, **options, &groups.opening(call, block))
          end
          # steep:ignore:end
        end
      end
    end
  end
end
