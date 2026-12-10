# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module SuiteShape
        OTHER_KIND = "the stored poka-yokes and their files aren't in the form that pym stores them in"
        private_constant(:OTHER_KIND)

        def self.files(value)
          case value
          when Hash then value.transform_values { |digest| text(digest) }
          else other_kind
          end
        end

        def self.poka_yokes(value)
          entries = value.is_a?(Array) ? value : other_kind
          entries.map { |entry| entry(entry) }
        end

        def self.entry(entry)
          parts = (entry.is_a?(Array) && entry.size >= 2) ? entry : other_kind
          parts.map { |part| text(part) }
        end

        def self.text(part)
          part.is_a?(String) ? part : other_kind
        end

        def self.other_kind
          raise(ArgumentError, OTHER_KIND)
        end
        private_class_method(:entry, :text, :other_kind)
      end
    end
  end
end
