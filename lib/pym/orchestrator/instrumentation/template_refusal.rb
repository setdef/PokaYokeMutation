# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/unsupported_error"
require_relative "../scope/templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class TemplateRefusal
        MESSAGE = "pym can't make red rabbits from ERB templates on Windows, where Herb, which finds their tags, " \
          "doesn't install, and %<path>s is in scope. Leave templates out with a pattern such as " \
          '"%<leave_out>s" after your other scope patterns, as in ' \
          '--scope "lib/**/*.rb" "app/**/*.rb" "%<leave_out>s".'
        private_constant(:MESSAGE)

        def file(_root, path)
          shown = SharedKernel::Generic::ProjectPaths::FileName.shown(path)
          raise(SharedKernel::Generic::UnsupportedError, format(MESSAGE, path: shown, leave_out: Scope::Templates::LEAVE_OUT))
        end
      end
    end
  end
end
