# frozen_string_literal: true

# Required before `pym verify` starts, this takes fork out of the process,
# so that Ruby answers as it does on Windows: Process.respond_to?(:fork) is
# false, and no form of fork can be called.
Process.singleton_class.undef_method(:fork)
Kernel.singleton_class.undef_method(:fork)
Kernel.undef_method(:fork)
