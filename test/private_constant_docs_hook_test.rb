# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/private_constant_docs")

# Checks that the gate counts each constant that a module's +const_added+ hook makes private as
# private, as Ruby does once the hook has run, and leaves the constants that the hook names public.
class PrivateConstantDocsHookTest < Minitest::Test
  parallelize_me!

  HOOK = <<~RUBY
    module A
      def self.const_added(name)
        super
        private_constant(name) unless %i[OPEN].include?(name)
      end
    end
  RUBY
  # The module's constants: OPEN, which the hook leaves public, and B, with C inside it.
  CONSTANTS = "module A\n  class B\n    C = 1\n  end\n  OPEN = 1\nend\n"
  # Every constant declared as public.
  PUBLIC = "module A\n  OPEN: Integer\n\n  class B\n    C: Integer\n  end\nend\n"
  private_constant(:HOOK, :CONSTANTS, :PUBLIC)

  def faults(hook, public: PUBLIC, internal: "")
    lib = [["lib/a.rb", hook], ["lib/a/b.rb", CONSTANTS]]
    PrivateConstantDocs.in_sources(lib, [["sig/a.rbs", public], ["sig/_internal/a.rbs", internal]])
  end

  def test_a_hook_that_calls_private_constant_makes_each_constant_of_its_module_private_but_those_it_names
    assert_equal(
      [
        "sig/a.rbs:4: A::B is private, so its signature belongs under sig/_internal/",
        "sig/a.rbs:5: A::B::C is private, so its signature belongs under sig/_internal/",
        "A::B is private, and no signature under sig/_internal/ declares it",
      ],
      faults(HOOK)
    )
  end

  def test_the_constants_that_a_hook_makes_private_are_clear_under_internal
    internal = "module A\n  class B\n    C: Integer\n  end\nend\n"

    assert_empty(faults(HOOK, public: "module A\n  OPEN: Integer\nend\n", internal:))
  end

  def test_a_hook_that_calls_no_private_constant_leaves_every_constant_public
    assert_empty(faults("module A\n  def self.const_added(name)\n    super\n    warn(:OPEN)\n  end\nend\n"))
  end

  def test_a_method_of_another_name_is_no_hook
    assert_empty(faults("module A\n  def self.added(name)\n    private_constant(name)\n  end\nend\n"))
  end

  def test_a_const_added_on_the_instances_is_no_hook
    assert_empty(faults("module A\n  def const_added(name)\n    private_constant(name)\n  end\nend\n"))
  end

  def test_a_hook_with_no_body_makes_nothing_private
    assert_empty(faults("module A\n  def self.const_added(name); end\nend\n"))
  end

  # A call on the module after its body is how each file made its constant private before the hook.
  def test_a_call_of_private_constant_on_a_module_with_a_hook_is_a_fault
    lib = [["lib/a.rb", HOOK], ["lib/a/b.rb", "#{CONSTANTS}\nA.private_constant(:B)\n"]]
    internal = "module A\n  class B\n    C: Integer\n  end\nend\n"
    sig = [["sig/a.rbs", "module A\n  OPEN: Integer\nend\n"], ["sig/_internal/a.rbs", internal]]

    assert_equal(
      ["lib/a/b.rb:8: A's const_added hook makes its constants private already, so remove A.private_constant(:B)."],
      PrivateConstantDocs.in_sources(lib, sig)
    )
  end

  # RuboCop's Style/ConstantVisibility asks for a call after each constant assignment.
  def test_a_call_of_private_constant_inside_a_module_with_a_hook_is_clear
    lib = "module A\n  CLOSED = 1\n  private_constant(:CLOSED)\nend\n"
    internal = "module A\n  CLOSED: Integer\nend\n"
    sig = [["sig/a.rbs", "module A\n  OPEN: Integer\nend\n"], ["sig/_internal/a.rbs", internal]]

    assert_empty(PrivateConstantDocs.in_sources([["lib/a.rb", HOOK], ["lib/a/closed.rb", lib]], sig))
  end
end
