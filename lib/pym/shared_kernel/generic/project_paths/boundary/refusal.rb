# frozen_string_literal: true

require_relative "../../unsupported_error"
require_relative "../file_name"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class Boundary
          class Refusal
            PATTERN = {
              outside: "A pattern matches \"%<name>s\", whose real path \"%<real>s\" is outside the project's root. " \
                "pym makes red rabbits from, and loads, only files inside the root. " \
                "Leave the file out of the patterns, or move it inside the root.",
              dangling: "A pattern matches \"%<name>s\", a symbolic link that leads to nothing. " \
                "Leave the link out of the patterns, or make it lead to a file inside the root.",
              unreadable: "A pattern matches \"%<name>s\", a file that the account running this command has no " \
                "permission to read. Leave the file out of the patterns, or give that account permission to read it.",
            }.freeze
            private_constant(:PATTERN)

            def initialize(root, messages = PATTERN)
              @folder = File.join(root, "")
              @messages = messages
            end

            def outside(path, real)
              UnsupportedError.new(format(@messages[:outside], name: shown(path), real: FileName.shown(real)))
            end

            def dangling(path)
              UnsupportedError.new(format(@messages[:dangling], name: shown(path)))
            end

            def unreadable(path)
              UnsupportedError.new(format(@messages[:unreadable], name: shown(path)))
            end

            private def shown(path)
              FileName.shown(path.b.delete_prefix(@folder))
            end
          end
        end
      end
    end
  end
end
