# frozen_string_literal: true

require "json"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class HtmlPage
        BUNDLE = File.expand_path("mutation-test-elements.js", File.dirname(__FILE__))
        TEMPLATE = <<~HTML
          <!DOCTYPE html>
          <html lang="en">
          <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <script>%<bundle>s</script>
          </head>
          <body>
          <mutation-test-report-app title-postfix="Poka-Yoke Mutation"%<events>s>
          To read this log, you need a browser that supports custom elements, such as a current Chrome, Firefox, or Safari.
          </mutation-test-report-app>
          <script>
          document.querySelector("mutation-test-report-app").report = %<report>s;
          </script>
          </body>
          </html>
        HTML
        private_constant(:BUNDLE, :TEMPLATE)

        def initialize(events: nil)
          @events = events ? " sse=#{events.encode(xml: :attr)}" : ""
        end

        def call(report)
          # JSON puts a "<" only inside a string, so writing it as an escape keeps every "</script" and "<!--" in the
          # source text from ending or changing the script element.
          json = JSON.generate(report.to_h).gsub("<", "\\u003C")
          format(TEMPLATE, bundle: File.read(BUNDLE, encoding: Encoding::UTF_8), report: json, events: @events)
        end
      end
    end
  end
end
