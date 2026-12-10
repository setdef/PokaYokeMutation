# frozen_string_literal: true

require_relative("support/usage_conformance")
require_relative("support/usage_spec")
require_relative("test_helper")
require "tmpdir"

# Holds pym.usage.kdl to Usage's specification, and checks that the check
# finds each kind of fault that the specification doesn't allow: a node or a
# property outside its vocabulary, a type outside its grammar or in an older
# spelling, and a settings file in a format that Usage doesn't read.
class UsageConformanceTest < Minitest::Test
  parallelize_me!

  HEAD = %(min_usage_version "7.5.0"\nname "ex"\nbin "ex"\nabout "An example"\n)
  GRAMMAR = ["option<float>", "list<string>", "uint|string", "map<string, list<url>>", "set<path>"].freeze
  private_constant(:HEAD, :GRAMMAR)

  def test_pym_usage_kdl_has_no_fault
    assert_empty(UsageConformance.new(UsageSpec::PATH).faults)
  end

  def test_a_node_outside_the_vocabulary_is_a_fault
    faults = faults_of(%(cmd "verify" help="Verify" {\n  flavor "mint"\n}\n))

    assert_match(/unsupported cmd key flavor/, faults.join)
  end

  def test_a_property_outside_the_vocabulary_is_a_fault
    faults = faults_of(%(flag "--force" help="Force" flavor="mint"\n))

    assert_match(/unsupported flag key flavor/, faults.join)
  end

  def test_an_older_spelling_of_a_type_is_a_fault
    faults = faults_of(config(%(prop "jobs" type="number")))

    assert_equal([%(The type of jobs is written "number", where Usage's grammar writes "float".)], faults)
  end

  def test_a_name_that_isnt_a_type_is_a_fault
    faults = faults_of(config(%(prop "andon" type="float|null")))

    assert_equal(["The type of andon names null, which Usage's types don't have."], faults)
  end

  def test_a_type_written_as_the_grammar_writes_it_is_no_fault
    props = GRAMMAR.each_with_index.map { |type, index| %(prop "p#{index}" type="#{type}") }

    assert_empty(faults_of(config(*props)))
  end

  def test_a_settings_file_in_a_format_that_usage_doesnt_read_is_a_fault
    faults = faults_of(config(%(file ".config/ex/config.kdl"), %(file "ex.toml"), %(file ".exrc" format="yaml")))

    assert_equal(
      ["The config file .config/ex/config.kdl isn't TOML, JSON, or YAML, the formats that Usage reads."],
      faults
    )
  end

  private def config(*lines)
    indented = lines.map { |line| "  #{line}\n" }
    "config {\n#{indented.join}}\n"
  end

  private def faults_of(body)
    Dir.mktmpdir do |folder|
      path = File.join(folder, "ex.usage.kdl")
      File.write(path, "#{HEAD}#{body}")
      UsageConformance.new(path).faults
    end
  end
end
