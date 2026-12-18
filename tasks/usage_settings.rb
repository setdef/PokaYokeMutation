# frozen_string_literal: true

# Before any other file of the gem, as in each of the gem's processes. The
# gemspec puts lib on the load path of the bundle.
require "pym/namespace"

require "psych"
require "pym/orchestrator/cli/choices"
require "pym/orchestrator/cli/usage/flags"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"
require "pym/orchestrator/configure/resolution"
require "pym/orchestrator/configure/types"
require "pym/orchestrator/log"
require "pym/orchestrator/scope/default"
require "pym/project_process/test_runners"
require_relative("usage_setting")

# The options of the configuration file in pym.usage.kdl, the Usage spec of
# the command line, written from the code and from the prose in
# tasks/usage_settings.yml, so that the spec and the options that pym takes
# can't differ.
#
#   UsageSettings.of_pym.spec(File.read("pym.usage.kdl")) # => "// The command line of `pym`, ..."
class UsageSettings
  PATH = "pym.usage.kdl"
  PROSE = File.expand_path("usage_settings.yml", File.dirname(__FILE__))
  HEADER = [
    "// rake usage:settings writes the rest of this file, the options of the configuration file, in the order of",
    "// PokaYokeMutation::Orchestrator::Configure::Config::OPTIONS: in the flagset that pym verify uses, the flag",
    "// of each, and in the config block, the option itself. It writes each one's flag, type, default, and choices",
    "// from the code, and its prose from tasks/usage_settings.yml. Edit those, not this part, and then run the",
    "// task to write it again. Usage reads settings files in TOML, JSON, and YAML alone, and pym reads",
    "// its KDL file itself, so the file is a source of the kind \"kdl\", which Usage leaves to the program that",
    "// declares it, and not a `file` (https://usage.jdx.dev/spec/reference/config).",
  ].freeze
  MARK = "// rake usage:settings writes the rest of this file"
  FILE = ".config/pym/config.kdl"
  public_constant(:PATH, :PROSE, :HEADER)
  private_constant(:MARK, :FILE)

  # The facts that the code holds about each option. The gem's constants are
  # private, so it takes them with const_get.
  class Facts
    # Takes the gem's namespace.
    def initialize(pym = PokaYokeMutation)
      orchestrator = pym.const_get(:Orchestrator)
      @default_scope = orchestrator::Scope::Default::PATTERNS
      @configure = orchestrator::Configure
      @config = @configure::Config
      @types = @configure::Types
      @cli = orchestrator::CLI
      @runners = pym.const_get(:ProjectProcess)::TestRunners::BY_NAME
      @levels = orchestrator::Log::LEVELS
    end

    # The options' names, in the order of Orchestrator::Configure::Config::OPTIONS.
    def names
      @config::OPTIONS.keys
    end

    # The setting of the option with the name, with its entry of `prose`, by
    # its name in the file.
    def setting(name, prose)
      key = @configure::Origin.kdl(PATH).spell(name)
      flag = @cli::Usage::Flags::VERIFY.find { |each| each.option == name }
      patterns = @types::PATTERN_LISTS.include?(name)
      UsageSetting.new(key, flag, @types::KINDS[name], *values(name), patterns, prose[key.to_sym])
    end

    # The option's default, the default that its flag shows, and its choices.
    private def values(name)
      given = @config::DEFAULTS[@config::OPTIONS[name]]
      symbol = name.to_sym
      [defaults.fetch(symbol, given), given, choices.fetch(symbol, [])]
    end

    # The defaults that Orchestrator::Configure::Config::DEFAULTS doesn't hold: Scope::Default gives the
    # scope, and the minitest test runner its files.
    private def defaults
      { scope: @default_scope, "minitest.testFiles": @runners["minitest"]::FILES }
    end

    private def choices
      {
        testRunner: @runners.keys,
        reporters: @cli::Choices::REPORTER_NAMES,
        logLevel: @levels,
        "dashboard.reportType": @types::REPORT_TYPES,
      }
    end
  end

  # The options of pym, with the prose of PROSE.
  def self.of_pym(facts = Facts.new)
    prose = Psych.safe_load_file(PROSE, symbolize_names: true)
    new(facts.names.map { |name| facts.setting(name, prose) })
  end

  # Takes the settings in the order the spec lists them.
  def initialize(settings)
    @settings = settings
  end

  # The spec's text: `text` up to the line that starts HEADER, then the
  # settings.
  def spec(text)
    start = text.index(MARK) || raise(ArgumentError, "#{PATH} has no line that starts its settings.")
    "#{text[0...start]}#{self}"
  end

  # The settings as the spec writes them: HEADER, the flagset "options", and
  # the config block.
  def to_s
    flagset = ['flagset "options" {', *@settings.flat_map(&:flag_lines), "}"]
    config = ["config {", %(  source "kdl" name="#{FILE}"), *@settings.flat_map(&:prop_lines), "}"]
    "#{[*HEADER, *flagset, '', *config].join("\n")}\n"
  end
end
