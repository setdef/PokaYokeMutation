# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")

# Checks which of the gate's checks a change to the pages' images can reach:
# only the REUSE tool and the link check.
class GateImpactImagesTest < Minitest::Test
  parallelize_me!

  def impact(*changed)
    GateImpact.new(changed, "0123abc")
  end

  def test_an_image_of_the_pages_does_not_reach_the_whole_gate
    refute_predicate(impact("docs/images/calipers.webp", "docs/guide.md"), :whole?)
  end

  def test_a_file_elsewhere_with_an_image_extension_reaches_the_whole_gate
    assert_predicate(impact("test/fixtures/sample_project/logo.webp"), :whole?)
  end

  def test_an_image_with_a_ruby_file_reaches_the_whole_gate
    assert_predicate(impact("docs/images/calipers.webp", "lib/a.rb"), :whole?)
  end

  def test_an_image_alone_runs_the_reuse_tool_and_the_link_check
    assert_equal(%w[reuse:lint docs:links], impact("docs/images/calipers.webp").checks)
  end

  def test_an_image_alone_reaches_no_test_file
    assert_empty(impact("docs/images/calipers.webp").tests)
  end

  def test_an_image_alone_names_the_files_and_what_runs
    assert_equal(
      "gate:impact: every file that differs from 0123abc is an image that only the REUSE tool and the link check " \
        "read (docs/images/calipers.webp), so only the REUSE tool and the link check run, and the other checks' " \
        "results at 0123abc hold.",
      impact("docs/images/calipers.webp").to_s
    )
  end

  def test_an_image_and_markdown_name_both_kinds
    assert_includes(
      impact("docs/images/calipers.webp", "docs/guide.md").to_s,
      "is Markdown that only RuboCop, the REUSE tool, and the link check read, or an image that only the REUSE " \
        "tool and the link check read ("
    )
  end
end
