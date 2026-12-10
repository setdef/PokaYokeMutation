# frozen_string_literal: true

require "ferro/usage_lib"
require_relative("help_section")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class HelpPage
          def initialize(spec, path)
            @spec = spec
            @path = path
          end

          def to_s
            # usage-lib 7.5.0 prints neither a command's env nodes nor its exit
            # codes on its help page. It wraps the text that follows the page's
            # examples, with a hanging indent for each line that starts with "- ".
            page = command.dup
            sections = [environment, exits].reject(&:empty?)
            page.after_help = [*sections, command.after_help || root_after_help].compact.join("\n\n")
            Ferro::UsageLib::Docs::Cli.render_help(@spec, page, true)
          end

          private def command
            @path.last || @spec.cmd
          end

          private def root_after_help
            @spec.after_help if @path.empty?
          end

          private def environment
            HelpSection.environment(command.envs)
          end

          private def exits
            HelpSection.exits(Ferro::UsageLib.effective_exit_codes(@spec, @path))
          end
        end
      end
    end
  end
end
