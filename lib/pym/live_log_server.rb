# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "namespace"

require_relative "live_log_server/server"
require_relative "live_log_server/site"
require_relative "shared_kernel/protocol/live_log_link/loopback"
require_relative "shared_kernel/protocol/live_log_link/token"

module PokaYokeMutation
  module LiveLogServer
    def self.run(page, input: $stdin, output: $stdout)
      token = SharedKernel::Protocol::LiveLogLink::Token.new(input.gets.to_s.chomp)
      listener = TCPServer.new(SharedKernel::Protocol::LiveLogLink::LOOPBACK, 0)
      host = announced(listener, output)
      Server.new(listener, input, Site.new(token:, host:, page: File.binread(page))).run
    end

    def self.announced(listener, output)
      port = listener.local_address.ip_port
      output.puts(port)
      output.flush
      "#{SharedKernel::Protocol::LiveLogLink::LOOPBACK}:#{port}"
    end
    private_class_method(:announced)
  end
end
