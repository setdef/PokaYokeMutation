# frozen_string_literal: true

require "rbconfig"
require_relative("../project")
require_relative("ruby_error")

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Project
        class Ruby < Data.define(:path, :version)
          PATH_VARIABLE = "PYM_PROJECT_RUBY"
          VERSION_VARIABLE = "PYM_PROJECT_RUBY_VERSION"
          VARIABLES = [PATH_VARIABLE, VERSION_VARIABLE].freeze
          public_constant(:PATH_VARIABLE, :VERSION_VARIABLE)
          STARTABLE = {
            false => -> (file) { File.executable?(file) },
            # Windows reads the name for File.executable?, and starts a program
            # whatever its name is, so a launcher with no .exe in its name is a
            # program when it begins as one does, with the bytes MZ.
            true => -> (file) { File.executable?(file) || begins_as_windows_program?(file) },
          }.freeze
          private_constant(:VARIABLES, :STARTABLE)

          def self.running
            # The orchestrator runs on the Ruby that the `pym` command started
            # with, which RubyGems' launcher or bundle exec chose, so the project's
            # bundle is installed for it.
            new(path: RbConfig.ruby, version: RUBY_VERSION)
          end

          def self.of(env, windows: Gem.win_platform?)
            unset, set = VARIABLES.partition { |name| blank?(env[name]) }
            return running if set.empty?
            raise(RubyError.one_of_the_two(set: set.first, unset: unset.first)) unless unset.empty?

            new(path: program(env[PATH_VARIABLE].to_s, windows:), version: env[VERSION_VARIABLE].to_s)
          end

          def environment
            { PATH_VARIABLE => path, VERSION_VARIABLE => version }
          end

          def self.program(path, windows:)
            # The project's processes start in the project's root, where a path
            # that is relative to the folder of the command means another file.
            full = File.absolute_path(path)
            return full if File.file?(full) && STARTABLE[windows].call(full)

            raise(RubyError.not_a_program(variable: PATH_VARIABLE, path:, other: VERSION_VARIABLE))
          end
          private_class_method(:program)

          def self.begins_as_windows_program?(file)
            File.binread(file, 2) == "MZ"
          rescue SystemCallError
            # A file that can't be read can't be started either.
            false
          end
          private_class_method(:begins_as_windows_program?)

          def self.blank?(value)
            # As bytes, because String#strip raises for a value that isn't UTF-8, and
            # an environment variable can hold any bytes.
            value.to_s.b.strip.empty?
          end
          private_class_method(:blank?)

          # @dynamic path, version
        end
      end
    end
  end
end
