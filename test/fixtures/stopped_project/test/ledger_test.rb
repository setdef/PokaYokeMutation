# frozen_string_literal: true

require "test_helper"

# While the file `hold` is in the project's folder, this poka-yoke, run with the
# red rabbit that makes `held?` true, writes its process's ID to the file
# `loading` and waits until a signal stops the verification.
class LedgerTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_total_adds
    assert_equal(5, Ledger.total(2, 3))
  end

  def test_more_compares
    assert(Ledger.more?(3, 2))
  end

  def test_held_is_false
    hold if Ledger.held?

    refute_predicate(Ledger, :held?)
  end

  private def hold
    return unless File.exist?(File.join(ROOT, "hold"))

    File.write(File.join(ROOT, "loading"), Process.pid.to_s)
    sleep
  end
end
