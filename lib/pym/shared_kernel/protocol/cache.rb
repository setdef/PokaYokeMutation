# frozen_string_literal: true

require_relative "cache/index"
require_relative "cache/lookup_table"
require_relative "cache/template_text"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Cache
        SOURCES = Index.new(name: "index", extension: ".rb")
        TEMPLATES = Index.new(name: "templates", extension: ".erb")
        private_constant(:SOURCES, :TEMPLATES)

        def self.write(directory, sources, templates = {})
          Index.check(sources.keys + templates.keys)
          # Binary writes, because a text-mode write on Windows turns each LF
          # into CRLF, and the instrumented source has to keep its bytes.
          SOURCES.write(directory, sources) { |file, source| File.binwrite(file, source) }
          TEMPLATES.write(directory, templates) { |file, template| template.write(file) }
        end

        def self.read(directory, separator = File::ALT_SEPARATOR)
          LookupTable.of(SOURCES.table(directory), separator)
        end

        def self.templates(directory, separator = File::ALT_SEPARATOR)
          LookupTable.of(TEMPLATES.table(directory), separator)
        end

        def self.original(file)
          TemplateText.original(file)
        end

        def self.text(file)
          # Ruby reads a source file as UTF-8 unless a magic comment says
          # otherwise, and compile honors that comment, so the bytes are read
          # as they are and only tagged.
          File.binread(file).force_encoding(Encoding::UTF_8)
        end
      end
    end
  end
end
