# frozen_string_literal: true

require_relative "../../../shared_kernel/protocol/live_log_link/loopback"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        module LaunchPage
          TEXT = <<~HTML
            <!DOCTYPE html>
            <html lang="en">
            <head>
            <meta charset="utf-8">
            <meta name="referrer" content="no-referrer">
            <meta http-equiv="refresh" content="0; url=%<address>s">
            <title>Poka-Yoke Mutation</title>
            </head>
            <body>
            <p><a href="%<address>s">Open the live HTML log of the verification.</a></p>
            </body>
            </html>
          HTML
          private_constant(:TEXT)

          def self.for(port, token)
            format(TEXT, address: "http://#{SharedKernel::Protocol::LiveLogLink::LOOPBACK}:#{port}/#{token}/")
          end
        end
      end
    end
  end
end
