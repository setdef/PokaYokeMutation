# frozen_string_literal: true

require "English"
require "net/http"
require "uri"
require_relative("../../../version")
require_relative("answer")
require_relative("api_key")
require_relative("failure")
require_relative("shown")
require_relative("wire")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Upload
          LIMIT = 180
          HEADERS = { "Content-Type": "application/json", "User-Agent": "pym/#{VERSION}" }.freeze
          ANNOUNCEMENT = "Sending the log to the dashboard: PUT %<url>s (%<bytes>s bytes, " \
            "with a time limit of %<limit>s seconds)."
          private_constant(:LIMIT, :HEADERS, :ANNOUNCEMENT)

          def self.from(env, log:)
            new(key: ApiKey.read(env), log:)
          end

          def initialize(key:, log:)
            @key = key
            @log = log
            @wire = Wire.new(LIMIT)
          end

          def call(url, body)
            raise(Failure, ApiKey::UNUSABLE) unless @key.usable?

            uri = address(url)
            @log.puts(format(ANNOUNCEMENT, url: uri, bytes: body.bytesize, limit: LIMIT))
            Answer.new(uri, @wire.call(uri, request(uri, body))).href
          end

          private def address(url)
            URI.parse(url).tap { |uri| uri.user = nil }
          rescue URI::InvalidURIError
            raise(Failure, "#{Shown.text(url)} isn't a URL: #{$ERROR_INFO}")
          end

          private def request(uri, body)
            @key.sign(Net::HTTP::Put.new(uri, HEADERS).tap { |message| message.body = body })
          end
        end
      end
    end
  end
end
