# frozen_string_literal: true

require_relative("../../../../test_helper")
require "ferro/kdl"
require "pym/orchestrator/configure/sources/kdl_fault"

module PokaYokeMutation
  # Checks how a fault that ferro-kdl reports reads at the end of a sentence
  # that starts with the file's name, with each of the parts it may lack.
  class KdlFaultTest < Minitest::Test
    parallelize_me!

    INPUT = "andon 50\n  zone {\n"
    private_constant(:INPUT)

    def test_gives_the_place_as_a_line_and_a_column_of_characters
      assert_equal(
        "isn't valid KDL at line 2, column 8: No closing '}' for child block.",
        fault(diagnostic(span: 16...17, message: "No closing '}' for child block"))
      )
    end

    def test_adds_the_parsers_help
      assert_equal(
        "isn't valid KDL at line 1, column 1: Bad. Do this instead.",
        fault(diagnostic(span: 0...1, message: "Bad", help: "Do this instead."))
      )
    end

    def test_takes_the_errors_message_for_a_diagnostic_without_one
      assert_equal(
        "isn't valid KDL at line 1, column 1: Failed to parse KDL document.",
        fault(diagnostic(span: 0...1, message: nil))
      )
    end

    def test_takes_the_errors_message_when_it_has_no_diagnostic
      assert_equal(
        "isn't valid KDL: Failed to parse KDL document.",
        Orchestrator::Configure::Sources::KdlFault.of(Ferro::Kdl::KdlError.new(input: INPUT, diagnostics: []))
      )
    end

    private def fault(diagnostic)
      Orchestrator::Configure::Sources::KdlFault.of(Ferro::Kdl::KdlError.new(input: INPUT, diagnostics: [diagnostic]))
    end

    private def diagnostic(span:, message:, help: nil)
      Ferro::Kdl::KdlDiagnostic.new(input: INPUT, span:, message:, label: nil, help:, severity: :Error)
    end
  end
end
