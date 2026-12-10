# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/scope/files"
require "pym/orchestrator/scope/templates"
require "tmpdir"

module PokaYokeMutation
  # Checks what counts as an ERB template, in any letter case, and the pattern
  # that leaves templates out.
  class ScopeTemplatesTest < Minitest::Test
    parallelize_me!

    def test_a_path_is_a_template_when_its_extension_is_erb_in_any_letter_case
      paths = %w[a.erb a.ERB a.Erb a.rb erb]

      assert_equal([true, true, true, false, false], paths.map { |path| Orchestrator::Scope::Templates.path?(path) })
    end

    def test_the_pattern_leaves_out_a_template_in_any_letter_case_and_no_other_file
      Dir.mktmpdir("pym-template-") do |root|
        %w[a.erb b.ERB c.Erb d.rb herb].each { |name| File.write(File.join(root, name), "") }

        left = Orchestrator::Scope::Files.new(root, ["*", Orchestrator::Scope::Templates::LEAVE_OUT]).to_a

        assert_equal(%w[d.rb herb], left)
      end
    end
  end
end
