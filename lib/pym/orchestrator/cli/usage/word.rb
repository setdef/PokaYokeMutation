# frozen_string_literal: true

require "ferro/usage_lib"
require_relative("../../../shared_kernel/generic/project_paths/file_name")
require_relative("given_value")
require_relative("left_word")
require_relative("named_flag")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class Word
          ROLE = Ferro::UsageLib::Parse::TokenRole
          private_constant(:ROLE)

          def initialize(token, typed)
            @token = token
            @typed = typed
          end

          def word
            @typed.word
          end

          def value
            @typed.value
          end

          def shown_value
            SharedKernel::Generic::ProjectPaths::FileName.shown(value)
          end

          def equals?
            @typed.valued? && @token.roles.none?(ROLE::Value)
          end

          def read(reading)
            readers = @token.roles.filter_map { |role| reader(role) }
            readers.flat_map { |reader| reader.read(reading) }
          end

          private def reader(role)
            case role
            when ROLE::Flag then NamedFlag.new(role, self)
            when ROLE::Value then GivenValue.new(role, self)
            when ROLE::Arg, ROLE::Command, ROLE::Refused then LeftWord.new(self)
            end
          end
        end
      end
    end
  end
end
