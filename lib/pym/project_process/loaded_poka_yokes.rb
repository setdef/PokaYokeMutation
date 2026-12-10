# frozen_string_literal: true

require "English"
require_relative "../shared_kernel/generic/unsupported_error"
require_relative "bundle_setup_error"

module PokaYokeMutation
  module ProjectProcess
    module LoadedPokaYokes
      def self.of(runner, writer)
        runner.load_poka_yokes
      rescue SharedKernel::Generic::UnsupportedError
        # The poka-yokes loaded, but `pym` can't run them, and that, not a failure to load, is why
        # the verification stops.
        said(writer, :unsupported)
      rescue BundleSetupError
        # The bundle is the project's too, and without it the poka-yokes can't
        # load, which is not a failure of theirs.
        said(writer, :unbundled)
      rescue StandardError, ScriptError, SystemExit
        # The poka-yokes are the project's, so what they raise is the project's to fix. Said here,
        # it reaches the orchestrator apart from a fault of pym's. The error is raised again, to end
        # the process as any failure does.
        said(writer, :unloaded)
      end

      def self.said(writer, line)
        error = (_ = $ERROR_INFO)
        writer.public_send(line, error)
        raise(error)
      end
      private_class_method(:said)
    end
  end
end
