# frozen_string_literal: true

require_relative("../log")
require_relative("reporter_names")
require_relative("types/kinds")
require_relative("value_types")
require_relative("web_address")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Types
        PATTERN_LISTS = %w[scope minitest.testFiles rspec.testFiles].freeze

        PERCENT = /\A(?:100|[1-9]?[0-9])%\z/
        REPORT_TYPES = %w[full mutationScore].freeze

        def self.list_of(what, conversion = AS_GIVEN)
          List.new(
            "#{what}, each a string",
            -> (value) { value.is_a?(Array) && value.all?(String) },
            conversion,
            [ValueTypes::STRING].freeze
          )
        end

        def self.number(description, range, conversion = AS_GIVEN)
          Kind.new(
            description,
            -> (value) { value.is_a?(Numeric) && value.finite? && range.cover?(value) && Float(value.to_s).finite? },
            conversion,
            [ValueTypes::NUMBER].freeze
          ).with(limits: Limits.within(range))
        end

        def self.strings(value)
          Array(value).map { |item| String(item) }
        end

        def self.utf8?(string)
          string.dup.force_encoding(Encoding::UTF_8).valid_encoding?
        end

        text_values = [ValueTypes::STRING].freeze
        percentage = number("a number from 0 to 100", 0..100)
        whole_percentage = Kind.new(
          "a whole number from 0 to 100",
          -> (value) { value.is_a?(Numeric) && percentage.accepts?(value) && value == value.floor },
          -> (value) { Float(value.to_s).to_i },
          [ValueTypes::WHOLE_NUMBER].freeze
        ).with(limits: Limits.within(0..100))
        percentage_or_null = OrNull.new(
          "a number from 0 to 100",
          -> (value) { value.nil? || percentage.accepts?(value) },
          AS_GIVEN,
          [ValueTypes::NUMBER].freeze
        ).with(limits: Limits.within(0..100))
        concurrency = Kind.new(
          'a whole number of 1 or more, or a percentage of the processors such as "50%"',
          -> (value) { (value.is_a?(Integer) && value >= 1) || (value.is_a?(String) && PERCENT.match?(value)) },
          AS_GIVEN,
          [ValueTypes::WHOLE_NUMBER, ValueTypes::STRING].freeze
        ).with(limits: Limits.within(1..))
        factor = number("a number of 0 or more", 0.., -> (value) { Float(value.to_s) })

        # Under the C locale, a command line's words are binary, and JSON writes a binary string
        # only when it is ASCII. The check of these options has already refused bytes that aren't
        # UTF-8.
        as_unicode = -> (items) { strings(items).map { |item| item.dup.force_encoding(Encoding::UTF_8) } }

        boolean = Switch.new("true or false", -> (item) { [true, false].include?(item) }, AS_GIVEN, [ValueTypes::BOOLEAN])
        *higher, lowest = Log::LEVELS.reverse_each.map(&:inspect)
        log_level = Kind.new(
          "one of #{higher.join(', ')}, or #{lowest}",
          -> (value) { Log::LEVELS.include?(value) },
          AS_GIVEN,
          text_values
        ).with(limits: Limits.among(Log::LEVELS))
        text = Kind.new("a string", -> (value) { value.is_a?(String) }, AS_GIVEN, text_values)
        base_url = Kind.new(
          "an http or https address with no query or fragment",
          -> (value) { WebAddress.valid?(value) },
          AS_GIVEN,
          [ValueTypes::WEB_ADDRESS].freeze
        )
        report_type = Kind.new(
          REPORT_TYPES.map(&:inspect).join(" or "),
          -> (value) { REPORT_TYPES.include?(value) },
          AS_GIVEN,
          text_values
        ).with(limits: Limits.among(REPORT_TYPES))
        anything = Kind.new("anything", -> (_value) { true })

        options = {
          scope: list_of("file patterns"),
          testRunner: text,
          reporters: list_of("reporter names", -> (value) { ReporterNames.of(value) }),
          concurrency:,
          "zone.yellow": whole_percentage,
          "zone.red": whole_percentage,
          andon: percentage_or_null,
          timeoutMS: number("a number of milliseconds, 0 or more", 0..),
          timeoutFactor: factor,
          greenRabbitTestTimeoutMinutes: number("a number of minutes, 0 or more", 0..),
          greenRabbitTestOnly: boolean,
          ignoreStatic: boolean,
          permit: list_of("language construct names"),
          allowEmpty: boolean,
          incremental: boolean,
          force: boolean,
          openReport: boolean,
          "minitest.testFiles": list_of("file patterns", as_unicode),
          "rspec.testFiles": list_of("file patterns", as_unicode),
          logLevel: log_level,
          "dashboard.project": text,
          "dashboard.version": text,
          "dashboard.module": text,
          "dashboard.baseUrl": base_url,
          "dashboard.reportType": report_type,
        }
        KINDS = Hash.new(anything).merge!(options.transform_keys(&:to_s)).freeze
        public_constant(:PATTERN_LISTS, :PERCENT, :REPORT_TYPES, :KINDS)
      end
    end
  end
end
