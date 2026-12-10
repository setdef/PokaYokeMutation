# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../test_helper")

# The program that stands in for the Stryker dashboard, and how to start it.
# See FakeDashboard, which the tests use, for what it answers.
module DashboardServer
  # What each scenario answers: a status, the body, and the headers. The
  # scenario "stall" reads the request and never answers it, and "nonsense"
  # answers with what isn't HTTP.
  SERVER = <<~'RUBY'
    require "json"
    require "socket"
    Thread.new do
      $stdin.read
      exit!(0)
    end
    long = "\e[2Jgone\n" + ("x" * 400)
    scenarios = {
      "ok" => [200, JSON.generate(href: "https://dashboard.test/reports/shop"), {}],
      "unauthorized" => [401, "no", {}],
      "error" => [500, "Internal server error", {}],
      "terminal" => [500, long, {}],
      "redirect" => [307, "", { "Location" => "http://127.0.0.1:1/elsewhere" }],
      "text" => [200, "not json", {}],
      "list" => [200, "[]", {}],
      "number" => [200, JSON.generate(href: 3), {}],
      "empty" => [200, "{}", {}],
      "control" => [200, JSON.generate(href: "\e[2J"), {}],
    }
    requests = []
    lock = Mutex.new
    server = TCPServer.new(ARGV.fetch(0), 0)
    $stdout.puts(server.addr[1])
    $stdout.flush
    loop do
      Thread.new(server.accept) do |client|
        verb, path = client.gets.split
        headers = {}
        while (line = client.gets.to_s.strip) != ""
          name, value = line.split(": ", 2)
          headers[name.downcase] = value
        end
        body = client.read(Integer(headers.fetch("content-length", "0"), 10)).force_encoding(Encoding::UTF_8).scrub
        if path == "/requests"
          answer = JSON.generate(lock.synchronize { requests })
          client.write("HTTP/1.1 200 OK\r\nContent-Length: #{answer.bytesize}\r\nConnection: close\r\n\r\n#{answer}")
        else
          lock.synchronize { requests << { verb:, path:, headers:, body: } }
          scenario = path.split("/")[1]
          case scenario
          when "stall" then client.read
          when "nonsense" then client.write("nonsense\r\n\r\n")
          else
            status, text, extra = scenarios.fetch(scenario)
            lines = ["HTTP/1.1 #{status} Answer", "Content-Length: #{text.bytesize}", "Connection: close"]
            lines.concat(extra.map { |name, value| "#{name}: #{value}" })
            client.write("#{lines.join("\r\n")}\r\n\r\n#{text}")
          end
        end
      ensure
        client.close
      end
    end
  RUBY

  public_constant(:SERVER)

  def self.launch(environment, address)
    IO.popen(environment, [*LeanRuby::COMMAND, "-e", SERVER, address], "r+")
  end
end
