# frozen_string_literal: true

require_relative("../../configure/origin")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        module Complaint
          def self.unknown(flags, flag)
            nearest = flags.suggest(flag)
            hint = nearest && " Did you mean #{nearest}?"
            "Unknown flag #{flag}.#{hint}"
          end

          def self.missing(flag)
            "The flag #{flag} needs a value."
          end

          def self.needless(flag)
            "The flag #{flag} doesn't take a value."
          end

          def self.true_or_false(flag, value)
            %(pym takes only true or false after #{flag}=, not "#{value}". Give #{flag}=true or #{flag}=false.)
          end

          def self.none_in_list(flag)
            %(pym refuses "#{Configure::Origin::NONE}" in the list of #{flag}. ) +
              %(Leave it out, or give #{flag}="" for an empty list.)
          end

          def self.none_with_reporters(flag)
            %(pym takes "#{Configure::Origin::NONE}" in the list of #{flag} only alone, for no reporters. ) +
              %(Leave it out, or give #{flag}=#{Configure::Origin::NONE} alone.)
          end
        end
      end
    end
  end
end
