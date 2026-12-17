# frozen_string_literal: true

require_relative("hand_tags")
require_relative("instrumentation_project")
require "pym/orchestrator/instrumentation/templates"

module PokaYokeMutation
  # A project of its own for the tests of what the instrumentation does with
  # an ERB template, with each template's tags written by hand, as HandTags
  # says.
  module ::TemplateInstrumentation
    include InstrumentationProject

    def setup
      super
      @tags = HandTags.new
    end

    # Writes the template whose parts are +parts+ to +name+.
    def template(name, *parts)
      write(name, @tags.template(*parts))
    end

    # Instruments +paths+, with each template's tags as written.
    def instrumented_templates(paths, **)
      instrumented(paths, templates: Orchestrator::Instrumentation::Templates.new(@tags), **)
    end

    # The ID, status, and reason of each red rabbit of +found+ without a
    # switch.
    def unrun_of(found)
      found.unrun.map { |result| [result.red_rabbit.id, result.status, result.status_reason] }
    end

    # The IDs of the red rabbits of +found+ that got a switch.
    def switched(found)
      found.red_rabbits.map(&:id)
    end
  end
end
