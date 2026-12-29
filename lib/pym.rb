# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "pym/namespace"

require_relative "pym/version"

module PokaYokeMutation
  def self.main(argv, env: ENV)
    # Required here and not at the top, so that a process that requires this file only for VERSION
    # loads neither the command nor ferro-usage_lib.
    require_relative("pym/orchestrator/cli")
    signals = Orchestrator::CLI::Terminal::Signals.system
    signals.watching { |stderr| Orchestrator::CLI.call(argv, env:, stderr:, signals:) }
  end
end
