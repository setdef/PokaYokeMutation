# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/incremental/fingerprint"

module PokaYokeMutation
  # Checks that a fingerprint tells lists of parts apart by their bytes, and
  # not by how the bytes split into parts.
  class FingerprintTest < Minitest::Test
    parallelize_me!

    def fingerprint(*parts)
      Orchestrator::Incremental::Fingerprint.of(parts)
    end

    def test_equal_parts_give_equal_fingerprints
      assert_equal(fingerprint("lib/cart.rb", "TOTAL = 1\n"), fingerprint("lib/cart.rb", "TOTAL = 1\n"))
    end

    def test_parts_that_join_to_the_same_bytes_give_different_fingerprints
      refute_equal(fingerprint("ab", "c"), fingerprint("a", "bc"))
    end

    def test_a_part_whose_bytes_are_not_valid_utf_8_has_a_fingerprint_of_its_bytes
      assert_equal(fingerprint("caf\xE9".b), fingerprint("caf\xE9".b.force_encoding(Encoding::ISO_8859_1)))
    end
  end
end
