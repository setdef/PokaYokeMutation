# frozen_string_literal: true

require_relative "../language_constructs/error_simulator/made"
require_relative "../language_constructs/instrumenter/result"
require_relative "../red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class InstrumentedFile < Data.define(:path, :name, :text, :source, :red_rabbits, :unrun, :red_rabbit_count)
        IGNORED = {
          no_switch_site: "pym can't build this red rabbit into your code at this place, so it can't run it through " \
            "your poka-yokes.",
          no_one_line_form: "pym can't write this red rabbit's change on one line, so it can't run the red rabbit " \
            "through your poka-yokes.",
          closes_tag: "This red rabbit's change contains %>, where a template engine would end the tag, so pym can't " \
            "run the red rabbit through your poka-yokes.",
        }.freeze
        private_constant(:IGNORED)

        def self.of(read, made, result)
          skipped = result.skipped
          new(
            path: read.path,
            name: read.name,
            text: read.text,
            source: result.source,
            red_rabbits: made.red_rabbits - skipped.map(&:red_rabbit),
            unrun: skipped.map { |skip| skipped_result(skip) } + made.ignored.map { |ignored| ignored_result(ignored) },
            red_rabbit_count: made.size
          )
        end

        def self.unchanged(read)
          nothing = LanguageConstructs::ErrorSimulator::Made.new(red_rabbits: [], ignored: [])
          of(read, nothing, LanguageConstructs::Instrumenter::Result.new(source: read.text, skipped: []))
        end

        def self.next_id(files)
          files.sum(&:red_rabbit_count) + 1
        end

        def source_entry
          [path, source]
        end

        def text_entry
          [name, text]
        end

        def self.skipped_result(skip)
          red_rabbit = skip.red_rabbit
          reason = skip.reason
          return RedRabbitResult.unrun(red_rabbit, "CompileError") if reason == :does_not_parse

          RedRabbitResult.unrun(red_rabbit, "Ignored", IGNORED[reason])
        end
        private_class_method(:skipped_result)

        def self.ignored_result(ignored)
          RedRabbitResult.unrun(ignored.red_rabbit, "Ignored", ignored.reason)
        end
        private_class_method(:ignored_result)

        # @dynamic path, name, text, source, red_rabbits, unrun, red_rabbit_count
      end
    end
  end
end
