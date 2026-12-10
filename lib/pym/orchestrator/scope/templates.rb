# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      module Templates
        EXTENSION = ".erb"
        LEAVE_OUT = "!**/*#{EXTENSION.gsub(/[a-z]/) { |letter| "[#{letter}#{letter.upcase}]" }}".freeze
        public_constant(:EXTENSION, :LEAVE_OUT)

        def self.path?(path)
          File.extname(path).casecmp?(EXTENSION)
        end
      end
    end
  end
end
