# frozen_string_literal: true

require_relative "../templates"
require_relative "evaluated"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Loader
        module EvaluationWatch
          EVALUATED = Evaluated.new([])
          TRACE = TracePoint.new(:script_compiled) { |trace| heard(trace) }
          public_constant(:EVALUATED, :TRACE)

          def self.start(paths)
            # Removing the constant before setting it again keeps Ruby from
            # warning that it is already initialized.
            remove_const(:EVALUATED)
            const_set(:EVALUATED, Evaluated.new(paths))
          end

          def self.watch(trace = TRACE, holder = ::PokaYokeMutation::Active)
            # Ruby compiles the text given to eval, instance_eval, class_eval, and module_eval
            # without calling load_iseq, so the hook can't serve it, and wrapping those methods
            # would run the text in the wrapper's frame, where the caller's local variables are
            # gone. So the watch learns of the text once Ruby has compiled it. A red rabbit test
            # runs no loading check, and Runtime.activate_red_rabbit stops the watch in a process
            # whose red rabbit becomes active later.
            trace.enable unless holder.id
            nil
          end

          def self.stop(trace = TRACE)
            trace.disable
            nil
          end

          def self.heard(trace, templates = Templates::CACHED)
            # A load or a require has no text, and comes through the hook.
            script = trace.eval_script
            return unless script

            where = "#{trace.path}:#{trace.lineno}"
            EVALUATED.compiled(script, where)
            # An engine evaluates the code that it compiled from a template under
            # the template's path, when it was given one.
            templates.compiled(script, trace.instruction_sequence.path, where) if templates.any?
          end

          def self.files
            EVALUATED.files
          end
        end
      end
    end
  end
end
