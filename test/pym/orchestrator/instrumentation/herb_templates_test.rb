# frozen_string_literal: true

require_relative("../../../support/herb_stand_in")
require_relative("../../../support/instrumentation_project")
require_relative("../../../test_helper")
require "pym/orchestrator/instrumentation/herb_templates"

module PokaYokeMutation
  # Checks that the templates in scope get their tags from Herb, which loads
  # once, at the first template, with a stand-in for Herb, so that it runs on
  # every system, Windows included, where Herb doesn't install.
  class HerbTemplatesTest < Minitest::Test
    include InstrumentationProject

    parallelize_me!

    def test_each_template_gets_its_tags_from_herb
      write("app/total.html.erb", "<p>\n<% a ")
      warnings = StringIO.new
      templates = Orchestrator::Instrumentation::HerbTemplates.new(-> { HerbStandIn.new })
      instrumented(%w[app/total.html.erb], warnings:, templates:)

      assert_equal(
        "Warning: pym doesn't make red rabbits from app/total.html.erb, because Herb can't read the template's " \
          "tags: ERB tag `<%` at (2:0) is missing closing `%>`, on line 2.\n",
        warnings.string
      )
    end

    def test_herb_loads_at_the_first_template_and_only_once
      loads = []
      templates = Orchestrator::Instrumentation::HerbTemplates.new(-> { HerbStandIn.new.tap { |herb| loads << herb } })

      assert_empty(loads)
      2.times { templates.file(@root, "app/total.html.erb") }

      assert_equal(1, loads.size)
    end

    def test_a_herb_that_does_not_load_raises_its_load_error
      error = LoadError.new("cannot load such file -- herb")
      templates = Orchestrator::Instrumentation::HerbTemplates.new(-> { raise(error) })

      assert_same(error, assert_raises(LoadError) { templates.file(@root, "app/total.html.erb") })
    end

    # The bundle holds Herb where Herb installs, which isn't Windows.
    def test_the_default_herb_is_the_module_that_its_gem_defines_where_the_bundle_holds_it
      if Gem.loaded_specs.key?("herb")
        assert_equal("Herb", Orchestrator::Instrumentation::HerbTemplates::HERB.call.name)
      else
        assert_raises(LoadError) { Orchestrator::Instrumentation::HerbTemplates::HERB.call }
      end
    end
  end
end
