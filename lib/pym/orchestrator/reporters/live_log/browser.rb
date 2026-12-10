# frozen_string_literal: true

require "English"
require "rbconfig"
require_relative "../../../shared_kernel/protocol/child_environment"
require_relative "group"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Browser
          SYSTEMS = {
            /darwin/ => -> (path, _environment) { ["/usr/bin/open", path] },
            /mswin|mingw/ => lambda do |path, environment|
              [File.join(environment.fetch("SystemRoot", "C:/Windows"), "explorer.exe"), path.tr("/", "\\")]
            end,
          }.freeze
          OTHER = -> (path, _environment) { ["xdg-open", path] }
          QUIET = { in: File::NULL, out: File::NULL, err: File::NULL, **GROUP }.freeze
          private_constant(:SYSTEMS, :OTHER, :QUIET)

          def self.for(environment, host_os: RbConfig::CONFIG["host_os"], process: Process)
            command = SYSTEMS.select { |pattern, _command| pattern.match?(host_os) }
              .values.first || OTHER
            new(-> (path) { command.call(path, environment) }, process)
          end

          def initialize(command, process)
            @command = command
            @process = process
            @pid = nil
          end

          def open(path)
            launch(@command.call(path))
          end

          def forget
            pid = @pid
            @process.wait(pid, Process::WNOHANG) if pid
            nil
          rescue Errno::ECHILD
            nil
          end

          private def launch(words)
            @pid = @process.spawn(SharedKernel::Protocol::ChildEnvironment.with, *words, QUIET)
            nil
          rescue SystemCallError
            "#{words.first} couldn't be run: #{$ERROR_INFO}"
          end
        end
      end
    end
  end
end
