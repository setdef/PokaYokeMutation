# frozen_string_literal: true

require_relative "../shared_kernel/generic/project_paths/boundary/refusal"
require_relative "../shared_kernel/verification/project"

module PokaYokeMutation
  module ProjectProcess
    class HelperRefusal < SharedKernel::Generic::ProjectPaths::Boundary::Refusal
      HELPER = {
        outside: "The test helper \"%<name>s\" has the real path \"%<real>s\", which is outside " \
          "the project's root. Only files inside the root are loaded. " \
          "Put the helper inside the root, or make its link lead to a file inside it.",
        dangling: "The test helper \"%<name>s\" is a symbolic link that leads to nothing. " \
          "Make the link lead to a file inside the root.",
        unreadable: "The test helper \"%<name>s\" is a file that the account running this command has no " \
          "permission to read. Give that account permission to read it.",
      }.freeze
      private_constant(:HELPER)

      def initialize(root)
        super(root, HELPER)
      end
    end
  end
end
