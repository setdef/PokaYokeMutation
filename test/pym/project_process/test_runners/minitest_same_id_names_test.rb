# frozen_string_literal: true

require_relative("../../../support/minitest_project")

# How the ID of a test in one of two files spells the file's name, with a
# small project loaded into this process.
#
# This class runs serially because its tests load test projects into this process, where their classes and the test
# framework's settings stay for every thread.
class MinitestSameIdNamesTest < Minitest::Test
  include MinitestProject

  SPEC = "require \"minitest/spec\"\ndescribe(\"Spelled\") { it(\"works\") { pass } }\n"
  # A quote, which is spelled with a backslash before it, then a space and a
  # letter that isn't ASCII, which stay as they are.
  AWKWARD_NAMES = { "test/it's_a_test.rb": SPEC, "test/café b_test.rb": SPEC }.freeze
  private_constant(:AWKWARD_NAMES, :SPEC)

  def test_a_file_in_an_id_has_its_name_spelled_as_the_name_of_a_file_is_shown
    poka_yokes = loaded(AWKWARD_NAMES).load_poka_yokes
    ids = poka_yokes.filter_map { |poka_yoke| poka_yoke.id if poka_yoke.id.start_with?("Spelled#") }

    assert_equal(
      ["Spelled#test_0001_works [test/café b_test.rb]", "Spelled#test_0001_works [test/it\\'s_a_test.rb]"], ids
    )
  end
end
