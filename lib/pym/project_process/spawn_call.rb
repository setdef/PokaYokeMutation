# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    class SpawnCall < Data.define(:arguments, :options)
      NEW = [true, 0].freeze
      private_constant(:NEW)

      def new_group?
        NEW.any?(pgroup)
      end

      private def pgroup
        # A caller can give the options as a Hash after the command, as
        # selenium-webdriver does, or as keywords.
        last = arguments.last
        given = options[:pgroup]
        (last.is_a?(Hash) && arguments.size > 1) ? last.fetch(:pgroup, given) : given
      end

      # @dynamic arguments, options
    end
  end
end
