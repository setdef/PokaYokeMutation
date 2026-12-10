# frozen_string_literal: true

require_relative("test_helper")

# Whether the suite writes to descriptors that Ruby doesn't move when it
# starts a child with redirected standard streams, as it does on Windows (see
# test_helper).
class StandardStreamsTest < Minitest::Test
  parallelize_me!

  STANDARD = [0, 1, 2].freeze
  private_constant(:STANDARD)

  # A test that captures the streams holds them for as long as it takes, so
  # the descriptors are read between two such tests.
  def test_the_suite_writes_to_descriptors_that_are_not_standard
    descriptors = _synchronize { [$stdout, $stderr].map(&:fileno) }

    assert_empty(descriptors & STANDARD)
  end
end
