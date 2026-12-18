# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# A project whose code renders an ERB template from its file with stdlib
# ERB, and whose configuration leaves `scope` at its default, which selects
# the template.
module TemplateProjectFiles
  TEMPLATE = "lib/receipt.text.erb"
  FILES = {
    ".config/pym/config.kdl": "test-runner \"minitest\"\nreporters \"json\"\n",
    "lib/receipt.rb": <<~RUBY,
      # frozen_string_literal: true

      require "erb"

      module Receipt
        def self.render(total, tax)
          ERB.new(File.read(File.join(__dir__, "receipt.text.erb"))).result_with_hash(total:, tax:)
        end
      end
    RUBY
    "lib/receipt.text.erb": "Total: <%= total + tax %>\n<% if total > 100 %>Free shipping\n<% end %>",
    "test/test_helper.rb": "require \"minitest/autorun\"\nrequire \"receipt\"\n",
    "test/receipt_test.rb": <<~RUBY,
      # frozen_string_literal: true

      require "test_helper"

      class ReceiptTest < Minitest::Test
        def test_total
          assert_equal("Total: 5\\n", Receipt.render(3, 2))
        end
      end
    RUBY
  }.freeze
  public_constant(:FILES, :TEMPLATE)
end

begin
  require("herb")
rescue LoadError
  # Herb doesn't install on Windows.
end

if defined?(Herb)
  # Runs `pym verify` as a user runs it on TemplateProjectFiles: the
  # template's red rabbits run through the poka-yokes like a Ruby file's, in
  # a forked child and in a fresh process alike.
  class EndToEndTemplatesTest < Minitest::Test
    include WholeRuns

    parallelize_me!

    def test_a_templates_red_rabbits_run_through_the_poka_yokes
      assert_template_statuses(run_in_copy(TemplateProjectFiles::FILES))
    end

    def test_the_same_where_ruby_has_no_fork
      assert_template_statuses(run_in_copy(TemplateProjectFiles::FILES, requires: [WITHOUT_FORK]))
    end

    def assert_template_statuses(outcome)
      assert_equal(0, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      red_rabbits = outcome.report["files"][TemplateProjectFiles::TEMPLATE]["mutants"]
      statuses = red_rabbits.to_h { |red_rabbit| [red_rabbit["replacement"].to_sym, red_rabbit["status"]] }

      expected = { "total - tax": "Killed", "total >= 100": "Survived" }

      assert_equal(expected, statuses.slice(*expected.keys))
    end
  end
else
  # Runs `pym verify` as a user runs it on TemplateProjectFiles where Herb
  # doesn't load, as on Windows: the verification stops before any red
  # rabbit runs, and says why.
  class EndToEndTemplatesRefusedTest < Minitest::Test
    include WholeRuns

    parallelize_me!

    def test_a_template_in_the_default_scope_stops_the_verification_and_says_why
      outcome = run_in_copy(TemplateProjectFiles::FILES)

      assert_equal(2, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      assert_includes(outcome.err, "pym can't make red rabbits from ERB templates on Windows")
    end
  end
end
