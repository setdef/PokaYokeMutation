# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/dashboard/path_part"

module PokaYokeMutation
  # Checks what a part of a report's path keeps, and what it escapes.
  class DashboardPathPartTest < Minitest::Test
    parallelize_me!

    def test_keeps_every_slash_and_every_character_that_a_path_holds
      assert_equal("github.com/acme/shop-1_x/feat/logging", part("github.com/acme/shop-1_x/feat/logging"))
    end

    def test_escapes_every_other_character_a_path_cant_hold_between_the_slashes
      assert_equal("a%20b/c%3Fd%23e/f%25g%26h", part("a b/c?d#e/f%g&h"))
    end

    def test_keeps_an_empty_part_empty_and_slashes_at_the_ends
      assert_equal(["", "/a/", "//"], ["", "/a/", "//"].map { |text| part(text) })
    end

    def test_escapes_a_character_outside_ascii_as_its_bytes
      assert_equal("caf%C3%A9/%E2%82%AC", part("café/€"))
    end

    private def part(text)
      Orchestrator::Reporters::Dashboard::PathPart.new(text).to_s
    end
  end
end
