# frozen_string_literal: true

require_relative "../test_helper"
require "minitest/mock"
require "net/http"
require "stringio"

# Stands in for GitHub's API, so the tests of GitHubAPI and the build cop read
# it through Net::HTTP itself, and never reach the network.
#
# +serving+ replaces +Net::HTTP.start+ for the length of a block with one that
# yields this object as the connection, which answers each request from a
# table of routes. +requests+ lists the path of each request it got,
# +authorizations+ the Authorization header of each, +hosts+ the host each was
# made to, +options+ the options of each connection, and +announcements+ the
# lines that announced each request on standard error.
class FakeGitHub
  # The API's address, which the tests give GitHubAPI.
  API = "https://api.github.test"
  public_constant(:API)

  attr_reader :requests, :authorizations, :hosts, :options, :announcements

  def initialize(routes)
    @routes = routes
    @requests = []
    @authorizations = []
    @hosts = []
    @options = []
    @announcements = []
  end

  def serving(&)
    stderr = $stderr
    $stderr = StringIO.new
    begin
      Net::HTTP.stub(:start, method(:start), &)
    ensure
      written = $stderr.string
      $stderr = stderr
      keep_announcements(written)
    end
  end

  def start(host, _port, **options)
    @hosts << host
    @options << options
    yield(self)
  end

  def request(request)
    @requests << request.path
    @authorizations << request["Authorization"]
    answer = @routes[request.path] || [404, "missing"]
    status, body = answer.respond_to?(:call) ? answer.call : answer
    response(status, body)
  end

  private def keep_announcements(written)
    announced, others = written.lines.partition { |line| line.start_with?("Asking GitHub: ") }
    @announcements.concat(announced.map(&:chomp))
    $stderr.print(others.join)
  end

  private def response(status, body)
    Net::HTTPResponse::CODE_TO_OBJ[status.to_s].new("1.1", status.to_s, "X").tap do |response|
      response.define_singleton_method(:body) { body }
    end
  end
end
