# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/forked_streams"

module PokaYokeMutation
  # What a forked child changes about its streams, on every system.
  class ForkedStreamsTest < Minitest::Test
    parallelize_me!

    def streamed(writer)
      File.open(File::NULL, "w") do |stdout|
        File.open(File::NULL, "w") do |stderr|
          ProjectProcess::ForkedStreams.call(writer, stdout, stderr)
          [stdout, stderr].each { |stream| stream.write("written\n") }
        end
      end
    end

    def test_a_forked_child_writes_its_standard_error_to_the_pipe_and_its_standard_output_nowhere
      reader, writer = IO.pipe
      streamed(writer)
      writer.close

      assert_equal("written\n", reader.read)
    ensure
      [reader, writer].each(&:close)
    end
  end
end
