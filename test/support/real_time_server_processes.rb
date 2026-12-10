# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../test_helper")
require "pym/orchestrator/reporters/live_log/recipe"
require "tmpdir"

module PokaYokeMutation
  # What a test of the report's server process starts it with: a page to serve,
  # a program to stand in for the server, and a reader of what a page hears.
  module ::RealTimeServerProcesses
    def with_page
      Dir.mktmpdir do |folder|
        page = File.join(folder, "report.html")
        File.write(page, "<p>report</p>")
        yield(page)
      end
    end

    def read_all(socket)
      text = +""
      while socket.wait_readable(10) && (chunk = socket.read_nonblock(65_536, exception: false)).is_a?(String)
        text << chunk
      end
      text
    end

    def ruby(script, seconds: 10.0)
      # A stand-in that needs neither RubyGems nor the bundle starts as the
      # server does, and never misses its deadline for the start of its process.
      words = -> (_page) { [*LeanRuby::COMMAND, "-e", script] }
      Orchestrator::Reporters::LiveLog::Recipe.new(words:, seconds:)
    end
  end
end
