# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        module EngineNew
          def new(text, *rest, **options, &)
            # On the engine's class, and not on its initialize, so that the
            # parameters of initialize stay the engine's own: Tilt reads those
            # of ERB#initialize to choose how it calls ERB.new. Erubi's and
            # Herb's engines take the template's path, when the caller gives
            # one, as :filename in their options, which come as a Hash or as
            # keywords.
            first = rest.first
            # A path can come as a Pathname.
            path = (first.is_a?(Hash) ? first : options)[:filename]&.to_s
            served = Templates.text(text, path, "#{name}.new")
            super(served || text, *rest, **options, &)
          end
        end
      end
    end
  end
end
