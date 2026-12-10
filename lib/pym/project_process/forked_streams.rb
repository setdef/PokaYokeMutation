# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module ForkedStreams
      def self.call(errors, stdout = $stdout, stderr = $stderr)
        # Nothing reads a child's standard output, so it goes nowhere.
        stdout.reopen(File::NULL, "w")
        stderr.reopen(errors)
        # Reopening turns sync off, and the child ends with exit!, which
        # flushes no buffer.
        stderr.sync = true
        nil
      end
    end
  end
end
