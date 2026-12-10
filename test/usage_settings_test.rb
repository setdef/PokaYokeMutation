# frozen_string_literal: true

require_relative("test_helper")

require "psych"
require_relative("../tasks/usage_settings")

# Checks that pym.usage.kdl holds the options that rake usage:settings
# writes, that tasks/usage_settings.yml has prose for each option and none
# for anything else, and how an option's flag and prop come out of the code.
class UsageSettingsTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  PROSE = {
    help: "One line",
    long_help: "First line\nsecond line",
    examples: ["andon 25"],
    choices: { info: "The usual" },
  }.freeze
  SCOPE = %w[lib/**/*.rb app/**/*.rb lib/**/*.erb app/**/*.erb !**/test/**/* !**/spec/**/* !**/*_test.rb !**/*_spec.rb]
    .map { |pattern| %("#{pattern}") }
    .join(" ")
  private_constant(:ROOT, :PROSE, :SCOPE)

  def test_the_spec_holds_the_options_that_the_task_writes
    spec = File.read(File.join(ROOT, UsageSettings::PATH), encoding: Encoding::UTF_8)

    assert_equal(UsageSettings.of_pym.spec(spec), spec, "Run rake usage:settings to write the options again.")
  end

  def test_the_prose_has_an_entry_for_each_option_and_no_other
    names = UsageSettings::Facts.new.names.map { |name| spelled(name) }

    assert_equal(names.sort!, Psych.safe_load_file(UsageSettings::PROSE).keys.sort!)
  end

  def test_a_value_that_may_be_absent_is_an_option_whose_flag_takes_none
    andon = setting("andon")
    lines = [*andon.flag_lines, andon.prop_lines.first]
    flag = %(  flag "--andon <RATE>" default="none" help="One line")

    assert_equal([flag, %(  prop "andon" type="option<float>" help="One line" {)], lines)
  end

  def test_a_list_of_patterns_takes_every_word_and_lists_its_default_in_the_prop
    scope = setting("scope")

    assert_equal(
      [%(  flag "-s --scope <PATTERNS>..." var=#true help="One line"), "    default #{SCOPE}"],
      [*scope.flag_lines, *scope.prop_lines.grep(/\A    default /)]
    )
  end

  def test_a_switch_has_its_no_form_and_a_boolean_default
    switch = setting("allowEmpty")

    assert_equal(
      [%(negate="--no-allow-empty" help="One line"), %(type="bool" default=#false help="One line" {)],
      [switch.flag_lines.first[/negate.*/], switch.prop_lines.first[/type.*/]]
    )
  end

  def test_an_option_with_choices_gives_them_to_its_flag_and_its_prop
    log_level = setting("logLevel")

    assert_equal(
      [%(    choices "trace" "debug" "info" "warn" "error" "fatal" "off"), %(      choice "info" help="The usual")],
      [log_level.flag_lines[1], *log_level.prop_lines.grep(/choice "info"/)]
    )
  end

  def test_the_prop_holds_the_flags_the_source_the_long_help_and_the_examples
    lines = setting("concurrency", default_note: "Every processor").prop_lines
    head = %(  prop "concurrency" type="uint|string" default_note="Every processor" help="One line" {)
    long_help = %(long_help #"""\nFirst line\nsecond line\n"""#)
    body = [%(cli "--concurrency" "-c"), %(source "kdl" "concurrency"), long_help]

    assert_equal([head, *body.map { |line| "    #{line}" }, %(    example "andon 25"), "  }"], lines)
  end

  def test_a_web_address_is_a_url_and_a_whole_number_a_uint
    assert_equal(%w[url uint], %w[dashboard.baseUrl zone.red].map { |name| setting(name).usage_type })
  end

  def test_a_string_with_a_quote_is_a_raw_string_with_one_hash_more_than_it_holds
    texts = ["plain", %(say "hi"), %(a "#b), "a\nb"]

    assert_equal(
      [%("plain"), %(#"say "hi""#), %(##"a "#b"##), %(#"""\na\nb\n"""#), "#true", "1.5"],
      [*texts.map { |text| KdlLiteral.string(text) }, KdlLiteral.value(true), KdlLiteral.value(1.5)]
    )
  end

  private def setting(name, prose = {})
    UsageSettings::Facts.new.setting(name, { spelled(name).to_sym => PROSE.merge(prose) })
  end

  private def spelled(name)
    PokaYokeMutation.const_get(:Orchestrator)::Configure::Origin.kdl(UsageSettings::PATH).spell(name)
  end
end
