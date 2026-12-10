# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "stringio"

# Checks that the pipeline gives its stages the stream for their warnings.
#
# This class runs serially because its tests capture standard output and standard error, which every thread shares.
class VerificationWarningsTest < Minitest::Test
  include PipelineRun
  include SampleValues

  def test_a_warning_about_a_file_goes_to_the_stream_the_verification_was_given
    File.write(File.join(@root, "lib/cart.rb"), "# pym permit next-line Nope\n#{SOURCE}")
    warnings = StringIO.new
    _out, err = capture_io { run_pipeline(Isolations.new(found:), warnings:) }

    assert_equal(
      ["", 'lib/cart.rb:1: warning: "Nope" isn\'t the name of a language construct'],
      [err, warnings.string[/\A.*construct/]]
    )
  end

  def test_that_warning_is_a_log_message_at_warn_and_the_one_for_a_pattern_that_cannot_be_read_is_not_one
    File.write(File.join(@root, "lib/cart.rb"), "# pym permit next-line Nope\nRegexp.new(\"(\")\n#{SOURCE}")
    written = %w[warn error].map do |level|
      warnings = StringIO.new
      run_pipeline(Isolations.new(found:), warnings:, level:)
      warnings.string.lines.map { |line| line[/"Nope"|can't read/] }
    end

    assert_equal([[%("Nope"), "can't read"], ["can't read"]], written)
  end
end
