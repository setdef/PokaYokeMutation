# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/witness_evidence")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/fingerprint"

module PokaYokeMutation
  # Checks what a witness of a run gathers as its evidence: which changes make
  # it differ from the evidence of an earlier run, and what the evidence says
  # changed.
  class WitnessTest < Minitest::Test
    GreenRabbitTestResult = SharedKernel::Verification::GreenRabbitTestResult
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:GreenRabbitTestResult, :PokaYokeResult)

    parallelize_me!

    include SampleValues
    include WitnessEvidence

    CHANGES = {
      tools: "the Ruby or the Prism that pym runs with",
      ruby: "the project's Ruby",
      options: "the options that the results rest on",
      scope: "the files in scope",
      loaded: "the files that the poka-yokes loaded",
      green_rabbit_test: "the poka-yokes that pym found in the green rabbit test, or what they reached,",
      suite: "the poka-yokes that pym found in the green rabbit test, or what they reached,",
    }.freeze
    private_constant(:CHANGES)

    def test_the_evidence_of_the_same_run_is_equal_and_names_no_change
      assert_equal([evidence, nil], [evidence, evidence.change_since(evidence)])
    end

    def test_each_member_that_differs_says_what_changed
      base = evidence
      other = { suite: base.suite.with(poka_yokes: []) }
      changed = base.members.to_h { |member| [member, base.with(member => other.fetch(member, "x" * 64))] }

      assert_equal(CHANGES, changed.transform_values { |each| each.change_since(base) })
    end

    def write_test_file(text)
      path = File.join(@root, sample_poka_yoke.file)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, text)
    end

    def test_a_changed_test_file_is_no_change_of_the_evidence_and_a_change_of_its_poka_yokes
      write_test_file("class Shop::DiscountTest; end\n")
      before = evidence
      write_test_file("class Shop::DiscountTest; def test_more; end; end\n")
      now = evidence

      assert_equal([nil, false], [now.change_since(before), now.poka_yokes_since(before).none?])
    end

    # The green rabbit test of a class whose poka-yoke comes from a module that
    # the class's file includes, with both files loaded.
    def found_from_module(class_file, module_file)
      poka_yoke = sample_poka_yoke.with(id: "CartTest#test_total", file: "test/cart_contract.rb")
      result = PokaYokeResult.new(poka_yoke:, status: "passed", failure_message: nil, duration_ms: 1.0)
      loaded = [class_file, module_file]
      GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, results: [result], buckets: {}, files_loaded: loaded)
    end

    # The class's file defines no test, so it is one of the loaded files.
    def test_a_changed_file_of_a_class_whose_poka_yokes_all_come_from_a_module_is_a_change_of_the_loaded_files
      module_file, class_file = %w[cart_contract.rb cart_test.rb].map { |name| File.join(@root, "test", name) }
      FileUtils.mkdir_p(File.dirname(module_file))
      File.write(module_file, "module CartContract; def test_total; end; end\n")
      File.write(class_file, "class CartTest; include CartContract; end\n")
      found = found_from_module(class_file, module_file)
      before = evidence(found:)
      File.write(class_file, "class CartTest; include CartContract; def setup; end; end\n")

      assert_equal("the files that the poka-yokes loaded", evidence(found:).change_since(before))
    end

    def test_the_same_test_files_are_no_change_of_the_poka_yokes
      write_test_file("class Shop::DiscountTest; end\n")

      assert_predicate(evidence.poka_yokes_since(evidence), :none?)
    end

    def test_the_tools_are_the_ruby_that_runs_pym_and_the_parser_it_is_given
      tools = Orchestrator::Incremental::Fingerprint.of(["Prism 2.1.0", RUBY_DESCRIPTION])

      assert_equal(tools, evidence.tools)
    end

    def test_another_parser_is_a_change_of_the_tools
      before = evidence
      @parser = "Prism 9.9.9"

      assert_equal("the Ruby or the Prism that pym runs with", evidence.change_since(before))
    end

    def test_another_path_of_the_projects_ruby_is_a_change_of_the_projects_ruby
      assert_equal("the project's Ruby", change(ruby_path: "/opt/ruby/bin/ruby"))
    end

    def test_the_same_text_under_another_name_is_a_change_of_the_files_in_scope
      assert_equal("the files in scope", change(texts: texts(name: "lib/other.rb")))
    end

    def test_a_changed_byte_of_a_file_in_scope_is_a_change_of_the_files_in_scope
      assert_equal("the files in scope", change(texts: texts("TOTAL = 2\n")))
    end

    def test_another_ruby_is_a_change_of_the_projects_ruby
      assert_equal("the project's Ruby", change(ruby: "4.0.11"))
    end

    def test_another_file_that_the_poka_yokes_loaded_is_a_change_of_the_loaded_files
      found = GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded: ["/app/lib/late.rb"])

      assert_equal("the files that the poka-yokes loaded", change(found:))
    end

    def test_the_evidence_survives_a_round_trip_through_json
      assert_equal(evidence, Orchestrator::Incremental::Evidence.from_json(evidence.to_json))
    end
  end
end
