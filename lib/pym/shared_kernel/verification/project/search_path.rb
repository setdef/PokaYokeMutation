# frozen_string_literal: true

require "rbconfig"
require_relative("../project")

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Project
        module SearchPath
          VARIABLE = "PATH"
          private_constant(:VARIABLE)

          def self.of(env, own_folder: RbConfig::CONFIG["bindir"].to_s)
            path = env[VARIABLE].to_s
            # As bytes, because String#split raises for a value that isn't valid in its encoding, and an
            # environment variable can hold any bytes.
            first, rest = path.b.split(File::PATH_SEPARATOR, 2)
            (first == own_folder.b) ? String.new(rest.to_s, encoding: path.encoding) : path
          end

          def self.environment(search_path)
            search_path ? { VARIABLE => search_path } : {}
          end
        end
      end
    end
  end
end
