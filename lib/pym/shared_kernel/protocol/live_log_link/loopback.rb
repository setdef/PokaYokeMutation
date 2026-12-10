# frozen_string_literal: true

require "ipaddr"
require "socket"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module LiveLogLink
        LOOPBACK = IPAddr.ntop([Socket::INADDR_LOOPBACK].pack("N"))
        public_constant(:LOOPBACK)
      end
    end
  end
end
