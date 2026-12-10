# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Error < StandardError
          UNSWITCHED = "An engine rendered these templates from their text and not from their instrumented text, " \
            "so pym can't simulate errors in them:"
          SHARED = "These templates have the same text, and a library rendered it without saying which file it read, " \
            "so pym can't tell which of them the library rendered, or simulate errors in them when it renders them:"
          ADVICE = "Render each of them through ERB, Erubi, Herb, Tilt, or ActionView, " \
            "or leave it out of scope with a pattern that starts with \"!\"."
          SHARED_ADVICE = "Give the engine the template's path, as Tilt and ActionView do, " \
            "or leave all but one of them out of scope with a pattern that starts with \"!\"."
          private_constant(:ADVICE, :SHARED, :SHARED_ADVICE, :UNSWITCHED)

          attr_reader :unswitched, :shared

          def self.listed(paths)
            shown = paths.map { |path| SharedKernel::Generic::ProjectPaths::FileName.shown(path) }
            shown.join(" and ")
          end

          class Section < Data.define(:heading, :phrase, :advice, :entries)
            def lines
              return [] if entries.empty?

              [heading, *entries.map { |templates, place| entry(templates, place) }, advice]
            end

            private def entry(templates, place)
              # A place comes from the project's code, so a terminal gets it
              # escaped.
              "  #{templates}, #{phrase} #{SharedKernel::Generic::ProjectPaths::FileName.shown(place)}"
            end

            # @dynamic heading, phrase, advice, entries
          end

          def initialize(unswitched, shared)
            @unswitched = unswitched.dup.freeze
            @shared = shared.dup.freeze
            super(sections.flat_map(&:lines).join("\n"))
          end

          private def sections
            compiled = @unswitched.to_h { |path, where| [SharedKernel::Generic::ProjectPaths::FileName.shown(path), where] }
            together = @shared.to_h { |paths, way| [Error.listed(paths), way] }
            [
              Section.new(UNSWITCHED, "compiled at", ADVICE, compiled),
              Section.new(SHARED, "by", SHARED_ADVICE, together),
            ]
          end

          # @dynamic unswitched, shared
        end
      end
    end
  end
end
