# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Stage
          UNEXPECTED = "A fresh run in the stage %<stage>s got %<event>s, which that stage doesn't take."
          private_constant(:UNEXPECTED)

          def spawn(_launch, _slotted, _recipe)
            unexpected("spawn")
          end

          def outputs
            unexpected("outputs")
          end

          def take(_ready)
            unexpected("take")
          end

          def wake_in
            unexpected("wake_in")
          end

          def done?
            unexpected("done?")
          end

          def ahead?
            false
          end

          def release(_run)
            unexpected("release")
          end

          def reap
            unexpected("reap")
          end

          def land(_landing)
            unexpected("land")
          end

          def stop
            nil
          end

          private def unexpected(event)
            raise(SharedKernel::Protocol::RunMessages::Error, format(UNEXPECTED, event:, stage: self.class.name))
          end
        end
      end
    end
  end
end
