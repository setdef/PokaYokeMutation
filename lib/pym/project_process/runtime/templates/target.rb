# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Target < Data.define(:owner, :method_name, :hook, :on_class)
          def self.within(mod, parts)
            first, *rest = parts
            return mod unless first

            found = child(mod, first)
            within(found, rest) if found
          end

          def self.child(mod, part)
            # A constant that waits to autoload isn't there yet, and asking for
            # it would load its library.
            found = mod.const_get(part, false) if mod.const_defined?(part, false) && !mod.autoload?(part, false)
            found if found.is_a?(Module)
          end

          def key
            [owner, method_name]
          end

          def hook_into(mod)
            place = on_class ? mod.singleton_class : mod
            place.prepend(hook) unless place.ancestors.include?(hook)
            nil
          end

          def loaded
            Target.within(Object, owner.split("::"))
          end

          # @dynamic owner, method_name, hook, on_class
        end
      end
    end
  end
end
