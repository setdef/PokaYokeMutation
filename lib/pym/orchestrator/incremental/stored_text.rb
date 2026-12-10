# frozen_string_literal: true

require "English"
require "json"
require_relative "../../shared_kernel/protocol/json_value"
require_relative "../../version"
require_relative "stored_run"
require_relative "unusable"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module StoredText
        OTHER_VERSION = "another version of pym stored them"
        UNREADABLE = "pym can't read stored results from the file (%<error>s)"
        OTHERS = "others"
        NOT_RUNS = %("others", the stored verifications of other options, isn't an array of objects)
        public_constant(:OTHERS)
        private_constant(:OTHER_VERSION, :UNREADABLE, :NOT_RUNS)

        def self.parse(text)
          reading { of(JSON.parse(text)) }
        end

        def self.of(object)
          raise(Unusable, OTHER_VERSION) unless object["pym"] == VERSION

          [StoredRun.from_h(object.except(OTHERS)), *others(object.fetch(OTHERS, []))]
        end

        def self.others(values)
          list = values.is_a?(Array) ? values : not_runs
          list.map { |value| value.is_a?(Hash) ? StoredRun.from_h(value) : not_runs }
        end

        def self.not_runs
          raise(ArgumentError, NOT_RUNS)
        end
        private_class_method(:not_runs)

        def self.reading
          yield
        rescue Unusable
          raise
        rescue
          # The file is in the project's folder, so any part of it can be wrong, and whatever
          # reading it raises means only that this verification can't reuse it.
          raise(Unusable, format(UNREADABLE, error: described($ERROR_INFO)))
        end

        def self.described(error)
          # The start of the first line, because the message can quote the
          # file, whose bytes can be invalid UTF-8.
          "#{error.class}: #{SharedKernel::Protocol::JsonValue.clean_text(error.to_s).lines.first.to_s.strip[0, 100]}"
        end
      end
    end
  end
end
