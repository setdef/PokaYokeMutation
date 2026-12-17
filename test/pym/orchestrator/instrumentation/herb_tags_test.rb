# frozen_string_literal: true

require_relative("../../../support/herb_stand_in")
require_relative("../../../support/testing/tag_parser_contract")
require_relative("../../../test_helper")
require "pym/orchestrator/instrumentation/herb_tags"

module PokaYokeMutation
  # The Herb adapter, against a stand-in that gives Herb's answers, so that
  # it runs on every system, Windows included, where Herb doesn't install.
  class HerbTagsTest < Minitest::Test
    include Testing::TagParserContract

    parallelize_me!

    def parser_under_test
      Orchestrator::Instrumentation::HerbTags.new(HerbStandIn.new)
    end

    # A time limit would make which tags Herb finds depend on the computer's
    # speed, and Herb stops counting errors past a cap.
    def test_it_asks_herb_for_the_erb_tags_alone_with_no_time_limit_and_no_cap_on_errors
      herb = HerbStandIn.new
      Orchestrator::Instrumentation::HerbTags.new(herb).call("é <%= a %>")

      assert_equal([{ html: false, analyze: false, timeout: 0, max_errors: nil }], herb.options)
    end
  end

  begin
    require("herb")
  rescue LoadError
    # Herb doesn't install on Windows, and the contract runs on its stand-in
    # there.
  end

  if defined?(::Herb)
    # The Herb adapter, against the Herb that the bundle holds.
    class HerbTagsWithHerbTest < Minitest::Test
      include Testing::TagParserContract

      parallelize_me!

      def parser_under_test
        Orchestrator::Instrumentation::HerbTags.new(::Herb)
      end

      # HerbStandIn gives the answers of this release, so the contract holds
      # the stand-in to the Herb that the app locks.
      def test_the_herb_that_the_stand_in_mirrors_is_the_one_the_bundle_holds
        assert_equal("0.11.3", ::Herb::VERSION)
      end
    end
  end
end
