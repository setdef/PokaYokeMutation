# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        GROUP = { true => { pgroup: true }, false => { new_pgroup: true } }[Process.respond_to?(:setpgid)]
        public_constant(:GROUP)
      end
    end
  end
end
