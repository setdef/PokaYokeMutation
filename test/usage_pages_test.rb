# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/usage_pages")

# Checks that each reference page that the usage command writes from
# pym.usage.kdl is the page that it writes now, and that a page the usage
# command can't write raises.
class UsagePagesTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  private_constant(:ROOT)

  def test_each_page_is_the_one_that_usage_writes_from_the_spec
    UsagePage::ALL.each do |page|
      assert_equal(
        page.text,
        File.read(File.join(ROOT, page.path), encoding: Encoding::UTF_8),
        "Run rake docs:usage_pages to write #{page.path} again."
      )
    end
  end

  def test_a_page_whose_template_usage_cant_read_raises
    page = UsagePage.new("docs/reference/missing.md", "tasks/usage_pages/missing.md.tera")

    error = assert_raises(UsageGeneration::Unwritten) { page.text }

    assert_match(%r{docs/reference/missing\.md}, error.message)
  end
end
