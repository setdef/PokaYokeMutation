# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        module ListedFolder
          PATTERN_CHARACTERS = /[*?\[\]{}\\]/n
          private_constant(:PATTERN_CHARACTERS)

          def self.of(folder = Dir.pwd)
            # As bytes, because a name that isn't valid UTF-8 makes gsub raise otherwise.
            escaped = folder.b.gsub(PATTERN_CHARACTERS) { |char| "\\#{char}" }
              .force_encoding(folder.encoding)
            Dir.glob(escaped).first || folder
          end
        end
      end
    end
  end
end
