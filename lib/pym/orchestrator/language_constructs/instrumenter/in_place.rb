# frozen_string_literal: true

require_relative "../../../shared_kernel/language_constructs/patch"
require_relative "../../../shared_kernel/language_constructs/patches"
require_relative "../source_code/heredocs"
require_relative "removed_bodies"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module InPlace
          def self.of(node, parsed, text)
            location = node.location
            # The bodies of the node's heredocs lie below it, where text with no
            # heredoc opener, such as a joined line, would leave them as code.
            bodies = RemovedBodies.after(SourceCode::Heredocs.in(parsed.value), location)
            SharedKernel::LanguageConstructs::Patches.apply(parsed.source.source, patches(bodies, location, text))
          end

          def self.patches(bodies, location, text)
            patch = SharedKernel::LanguageConstructs::Patch
            [*bodies.map { |body| patch.remove(body) }, patch.replace(location, text)]
          end
          private_class_method(:patches)
        end
      end
    end
  end
end
