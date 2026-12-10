# frozen_string_literal: true

require "English"
require_relative "../../../shared_kernel/protocol/live_log_link/loopback"
require_relative "browser"
require_relative "server_process"
require_relative "showing"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Session
          SERVING = "Opening the live HTML log in a browser, which gets each result from a server at %<address>s " \
            "until the verification ends. If no browser opens, open %<path>s yourself."
          UNOPENED = "pym didn't open a browser: %<why>s. Open %<path>s in a browser to see the log while the " \
            "verification goes on."
          UNSERVED = "pym can't open the live HTML log in a browser, because %<why>s. The verification goes on " \
            "without it."
          DROPPED = "pym ended the live log's server, because %<why>s. The page in your browser keeps what it shows, " \
            "and the verification goes on without it."
          private_constant(:SERVING, :UNOPENED, :UNSERVED, :DROPPED)

          def self.for(environment, folders:, log:)
            new(folders:, log:, browser: Browser.for(environment))
          end

          def initialize(folders:, log:, browser:)
            @folders = folders
            @log = log
            @browser = browser
            @shown = Showing::None
          end

          def open(page, server: ServerProcess)
            shown = @shown = Showing.start(@folders, page, server)
            launch(shown.opener, shown.port)
          rescue ServerProcess::Failure
            refuse("its server failed to start: #{$ERROR_INFO}")
          end

          def refuse(why)
            @log.puts(format(UNSERVED, why:))
          end

          def tell(line)
            @shown.tell(line)
          rescue ServerProcess::Failure
            drop($ERROR_INFO.to_s)
          end

          def close
            shown = @shown
            @shown = Showing::None
            shown.close(@folders)
            @browser.forget
          end

          private def drop(why)
            close
            @log.puts(format(DROPPED, why:))
            nil
          end

          private def launch(path, port)
            @log.puts(format(SERVING, address: "#{SharedKernel::Protocol::LiveLogLink::LOOPBACK}:#{port}", path:))
            failure = @browser.open(path)
            @log.puts(format(UNOPENED, why: failure, path:)) if failure
          end
        end
      end
    end
  end
end
