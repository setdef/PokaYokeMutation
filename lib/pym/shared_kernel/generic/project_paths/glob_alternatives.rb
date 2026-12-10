# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class GlobAlternatives
          GROUP = /\A((?:[^\\]|\\.)*?)\{((?:[^{}\\]|\\.)*)\}(.*)\z/mn
          SEPARATOR = /(?<!\\),/n
          private_constant(:GROUP, :SEPARATOR)

          def self.parts(body)
            # String#split gives no part for an empty string, and an empty group is
            # one empty alternative.
            body.empty? ? [body] : body.split(SEPARATOR, -1)
          end

          def initialize(pattern)
            @pattern = pattern.b
          end

          def to_a
            found = GROUP.match(@pattern) or return [@pattern]

            replaced(found)
          end

          private def replaced(found)
            before, body, after = found.captures
            kind = self.class
            patterns = kind.parts(body.to_s).flat_map { |part| kind.new("#{before}#{part}#{after}").to_a }
            patterns.uniq
          end
        end
      end
    end
  end
end
