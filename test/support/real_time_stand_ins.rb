# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/reporters/live_log/server_process"

module PokaYokeMutation
  # Stand-ins for the report's server and the user's browser, which record what
  # a session gives them.
  module ::RealTimeStandIns
    # Stands in for PokaYokeMutation::Orchestrator::Reporters::LiveLog::ServerProcess: records the page, the
    # token, the lines, and the stops.
    class Server
      attr_reader :page, :token, :lines, :stops

      def self.failure
        nil
      end

      def self.start(page, token)
        reason = failure
        raise(Orchestrator::Reporters::LiveLog::ServerProcess::Failure, reason) if reason

        new(File.read(page, encoding: Encoding::UTF_8), token).tap { |server| started << server }
      end

      # What each server class that a test makes records; this one records
      # nowhere.
      def self.started
        []
      end

      def initialize(page, token)
        @page = page
        @token = token
        @lines = []
        @stops = 0
      end

      def port
        52_344
      end

      def tell(line)
        @lines << line
        nil
      end

      def stop
        @stops += 1
        nil
      end
    end

    # A server that never starts.
    class Unstarted < Server
      def self.failure
        "it ended before it listened"
      end
    end

    # A server that falls behind at its first line.
    class Behind < Server
      def tell(line)
        super
        raise(Orchestrator::Reporters::LiveLog::ServerProcess::Failure, "it fell too far behind")
      end
    end

    # Stands in for PokaYokeMutation::Orchestrator::Reporters::LiveLog::Browser: records the text of each file
    # that it opens, and gives `failure`.
    class Browser
      attr_reader :opened, :forgotten

      def initialize(failure = nil)
        @failure = failure
        @opened = []
        @forgotten = 0
      end

      def open(path)
        @opened << File.read(path, encoding: Encoding::UTF_8)
        @failure
      end

      def forget
        @forgotten += 1
        nil
      end
    end

    # A new class of `base` that records the servers it starts, for one test.
    def server_class(base = Server)
      started = []
      Class.new(base) { define_singleton_method(:started) { started } }
    end
  end
end
