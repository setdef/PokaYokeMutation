# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/cache/contents"
require_relative "../../shared_kernel/protocol/cache/template_text"
require_relative "../scope/templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      module CachedFiles
        def self.of(files)
          templates, ruby = files.partition { |file| Scope::Templates.path?(file.name) }
          SharedKernel::Protocol::Cache::Contents.new(
            sources: ruby.to_h(&:source_entry),
            templates: templates.to_h { |file| entry(file) }
          )
        end

        def self.entry(file)
          [file.path, SharedKernel::Protocol::Cache::TemplateText.new(text: file.text, instrumented: file.source)]
        end
        private_class_method(:entry)
      end
    end
  end
end
