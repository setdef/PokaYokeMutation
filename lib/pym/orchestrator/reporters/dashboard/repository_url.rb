# frozen_string_literal: true

require "uri"
require_relative("failure")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class RepositoryUrl
          SCP_LIKE = %r{\A[^/@:]+@(?<host>[^/:]*):}
          private_constant(:SCP_LIKE)

          def initialize(text)
            @text = text
          end

          def host
            scp_host || uri_host
          end

          private def scp_host
            found = SCP_LIKE.match(@text)
            named(found[:host]) if found
          end

          private def uri_host
            named(URI.parse(@text).host)
          rescue URI::InvalidURIError
            named(nil)
          end

          private def named(name)
            text = name.to_s
            return text unless text.empty?

            raise(Failure, %(The environment variable "CIRCLE_REPOSITORY_URL" has no host: #{@text.inspect}.))
          end
        end
      end
    end
  end
end
