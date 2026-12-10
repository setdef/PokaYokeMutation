# frozen_string_literal: true

require "json"
require "net/http"
require_relative("../../../shared_kernel/protocol/dashboard_api_key_variable")
require_relative("failure")
require_relative("shown")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Answer
          UNAUTHORIZED = "The dashboard answered 401 Unauthorized to PUT %<url>s. Check the API key in the " \
            "#{SharedKernel::Protocol::DashboardApiKeyVariable::NAME} environment variable.".freeze
          REFUSED = "The dashboard answered %<code>s to PUT %<url>s. Its answer: %<body>s"
          NO_HREF = "The dashboard answered %<code>s to PUT %<url>s, but its answer isn't a JSON object with an " \
            "href: %<body>s"
          PRINTABLE = /\A[[:print:]]+\z/
          private_constant(:UNAUTHORIZED, :REFUSED, :NO_HREF, :PRINTABLE)

          def initialize(url, response)
            @url = url
            @response = response
          end

          def href
            case @response
            when Net::HTTPSuccess then found || refuse(NO_HREF)
            when Net::HTTPUnauthorized then refuse(UNAUTHORIZED)
            else refuse(REFUSED)
            end
          end

          private def found
            link = Hash.try_convert(JSON.parse(@response.body.to_s))&.fetch("href", nil)
            link if link.is_a?(String) && PRINTABLE.match?(link)
          rescue JSON::ParserError
            nil
          end

          private def refuse(message)
            raise(Failure, format(message, url: @url, code: @response.code, body: Shown.text(@response.body)))
          end
        end
      end
    end
  end
end
