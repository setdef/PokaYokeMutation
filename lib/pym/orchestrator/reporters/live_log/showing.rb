# frozen_string_literal: true

require_relative "launch_page"
require_relative "server_process"
require_relative "tokens"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Showing
          FOLDER = "pym-report-"
          private_constant(:FOLDER)

          module None
            def self.tell(_line)
              nil
            end

            def self.close(_folders)
              nil
            end
          end

          attr_reader :port, :opener

          def self.start(folders, page, server)
            folder = folders.make(FOLDER)
            begin
              served(folder, page, server)
            rescue ServerProcess::Failure
              folders.remove(folder)
              raise
            end
          end

          def initialize(folder, server)
            @folder = folder
            @server = server
            @port = server.port
            @opener = File.join(folder, "open.html")
          end

          def lead(token)
            File.binwrite(@opener, LaunchPage.for(@port, token.to_s))
            nil
          end

          def tell(line)
            @server.tell(line)
          end

          def close(folders)
            @server.stop
            folders.remove(@folder)
          end

          def self.served(folder, page, server)
            token = Tokens.random
            new(folder, server.start(write(folder, "report.html", page), token.to_s)).tap { |shown| shown.lead(token) }
          end
          private_class_method(:served)

          def self.write(folder, name, text)
            File.join(folder, name).tap { |path| File.binwrite(path, text) }
          end
          private_class_method(:write)

          # @dynamic port, opener
        end
      end
    end
  end
end
