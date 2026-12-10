# frozen_string_literal: true

require_relative("support/scratch_clone")
require_relative("support/throwaway_tests")
require_relative("test_helper")
require "concurrent/promises"
require "fileutils"
require "tmpdir"

# Whether a test that waits while another test makes the scratch clone is
# charged for the wait.
class ScratchCloneTest < Minitest::Test
  parallelize_me!

  BASE = ScratchClone.const_get(:Base)
  private_constant(:BASE)

  def test_a_test_that_waits_while_another_makes_the_clone_is_not_charged_for_the_wait
    Dir.mktmpdir("pym-scratch-clone-") do |folder|
      base = BASE.new
      making = making_slowly(base, File.join(folder, "first"))
      errors = ThrowawayTests.errors_of_body(1) { base.in(File.join(folder, "second"), "second-origin") { flunk } }
      making.value!

      assert_empty(errors)
      assert_equal("url = second-origin", File.read(config(File.join(folder, "second"))))
    end
  end

  # Makes a stand-in for the pair in +folder+ through +base+, which takes
  # longer than the bound of a second, and gives the future of it once the
  # making has begun.
  private def making_slowly(base, folder)
    begun = Thread::Queue.new
    making = Concurrent::Promises.future_on(:io) do
      base.in(folder, "first-origin") do
        begun << true
        sleep(1.5)
        FileUtils.mkdir_p(File.dirname(config(folder)))
        File.write(config(folder), "url = first-origin")
      end
    end
    making.tap { begun.pop }
  end

  private def config(folder)
    File.join(folder, "work", ".git", "config")
  end
end
