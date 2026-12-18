# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/unsupported_error"
require_relative "../scope/default"
require_relative "../scope/templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class TemplateRefusal
        MESSAGE = "pym can't make red rabbits from ERB templates on Windows, where Herb, which finds their tags, " \
          "doesn't install, and %<path>s is in scope. Leave templates out with a pattern such as " \
          "\"%<leave_out>s\" after your other scope patterns. To select what the default scope selects, " \
          "without templates, pass --scope %<default_without_templates>s."
        DEFAULT_WITHOUT_TEMPLATES = Scope::Default::WITHOUT_TEMPLATES.map(&:inspect).join(" ").freeze
        private_constant(:MESSAGE, :DEFAULT_WITHOUT_TEMPLATES)

        def file(_root, path)
          shown = SharedKernel::Generic::ProjectPaths::FileName.shown(path)
          advice = { leave_out: Scope::Templates::LEAVE_OUT, default_without_templates: DEFAULT_WITHOUT_TEMPLATES }
          raise(SharedKernel::Generic::UnsupportedError, format(MESSAGE, path: shown, **advice))
        end
      end
    end
  end
end
