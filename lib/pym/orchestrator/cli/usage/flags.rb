# frozen_string_literal: true

require_relative("flag")
require_relative("plain_flag")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        module Flags
          NO_COLOR = PlainFlag.new("--no-color")
          VERIFY = [
            Flag.new("scope", "PATTERNS", :list),
            Flag.new("testRunner", "NAME", :text),
            Flag.new("reporters", "NAMES", :list_or_none),
            Flag.new("concurrency", "N", :number),
            Flag.new("maxTestRunnerReuse", "N", :number),
            Flag.new("zone.yellow", "RATE", :number),
            Flag.new("zone.red", "RATE", :number),
            Flag.new("andon", "RATE", :number_or_none),
            Flag.new("timeoutMS", "MS", :number),
            Flag.new("timeoutFactor", "FACTOR", :number),
            Flag.new("greenRabbitTestTimeoutMinutes", "MINUTES", :number),
            Flag.new("greenRabbitTestOnly", nil, :switch),
            Flag.new("ignoreStatic", nil, :switch),
            Flag.new("permit", "NAMES", :list),
            Flag.new("allowEmpty", nil, :switch),
            Flag.new("incremental", nil, :switch),
            Flag.new("force", nil, :switch),
            Flag.new("openReport", nil, :switch),
            Flag.new("minitest.testFiles", "PATTERNS", :list),
            Flag.new("rspec.testFiles", "PATTERNS", :list),
            Flag.new("logLevel", "LEVEL", :text),
            Flag.new("dashboard.project", "NAME", :text),
            Flag.new("dashboard.version", "VERSION", :text),
            Flag.new("dashboard.module", "NAME", :text),
            Flag.new("dashboard.baseUrl", "URL", :text),
            Flag.new("dashboard.reportType", "TYPE", :text),
          ].freeze
          SERVE = [Flag.new("port", "PORT", :number), Flag.new("address", "ADDRESS", :text)].freeze
          NO_INPUT = PlainFlag.new("--no-input")
          INIT = VERIFY.select { |flag| flag.option.match?(/\A(?:testRunner|reporters)\z/) }
            .freeze
          public_constant(:NO_COLOR, :NO_INPUT, :VERIFY, :INIT, :SERVE)

          def self.config_file
            Flag.new("configFile", "PATH", :text)
          end
        end
      end
    end
  end
end
