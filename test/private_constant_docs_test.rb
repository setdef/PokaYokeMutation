# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/private_constant_docs")

# Checks that the gate names each signature on the wrong side of sig/_internal/ for its constant's
# visibility, and each private constant that no signature there declares.
class PrivateConstantDocsTest < Minitest::Test
  parallelize_me!

  LIB = "module A\n  class B\n    LIMIT = 1\n    NAME = 2\n    private_constant(:LIMIT)\n  end\nend\n"
  PUBLIC = "module A\n  class B\n    NAME: Integer\n\n    def run: () -> void\n  end\nend\n"
  INTERNAL = "module A\n  class B\n    LIMIT: Integer\n  end\nend\n"
  private_constant(:LIB, :PUBLIC, :INTERNAL)

  def faults(lib: LIB, public: PUBLIC, internal: INTERNAL)
    PrivateConstantDocs.in_sources([["lib/a.rb", lib]], [["sig/a.rbs", public], ["sig/_internal/a.rbs", internal]])
  end

  def test_a_private_constant_declared_under_internal_and_a_public_one_declared_outside_are_clear
    assert_empty(faults)
  end

  def test_a_private_constant_declared_outside_internal_is_a_fault
    public = "module A\n  class B\n    NAME: Integer\n\n    LIMIT: Integer\n  end\nend\n"

    assert_equal(
      ["sig/a.rbs:5: A::B::LIMIT is private, so its signature belongs under sig/_internal/"],
      faults(public:)
    )
  end

  def test_a_constant_inside_a_private_namespace_is_private_too
    lib = "module A\n  module C\n    X = 1\n  end\n  private_constant(:C)\nend\n"
    public = "module A\n  module C\n    X: Integer\n  end\nend\n"

    assert_equal(
      [
        "sig/a.rbs:2: A::C is private, so its signature belongs under sig/_internal/",
        "sig/a.rbs:3: A::C::X is private, so its signature belongs under sig/_internal/",
        "A::C is private, and no signature under sig/_internal/ declares it",
],
      faults(lib:, public:, internal: "")
    )
  end

  def test_a_public_constant_of_the_library_declared_under_internal_is_a_fault
    internal = "module A\n  class B\n    LIMIT: Integer\n\n    NAME: Integer\n  end\nend\n"

    assert_equal(
      ["sig/_internal/a.rbs:5: A::B::NAME is public, so its signature belongs outside sig/_internal/"],
      faults(internal:)
    )
  end

  def test_a_public_module_under_internal_that_declares_a_method_is_a_fault
    internal = "module A\n  def self.run: () -> void\n\n  class B\n    LIMIT: Integer\n  end\nend\n"

    assert_equal(
      ["sig/_internal/a.rbs:1: A is public, so its signature belongs outside sig/_internal/"],
      faults(internal:)
    )
  end

  def test_a_declaration_under_internal_of_a_constant_that_the_library_does_not_define_is_clear
    assert_empty(faults(internal: "#{INTERNAL}module Open3\n  def self.popen2: () -> void\nend\n"))
  end

  def test_a_private_constant_that_no_signature_under_internal_declares_is_a_fault
    assert_equal(["A::B::LIMIT is private, and no signature under sig/_internal/ declares it"], faults(internal: ""))
  end

  def test_a_call_of_private_constant_on_a_named_module_makes_its_constant_private
    lib = "module A\n  class B\n  end\nend\nA.private_constant(:B)\n"

    assert_equal(
      ["sig/a.rbs:2: A::B is private, so its signature belongs under sig/_internal/"],
      faults(
        lib:,
        public: "module A\n  class B\n  end\nend\n",
        internal: "module A\n  class B\n  end\nend\n"
      )
    )
  end

  def test_a_call_of_private_constant_on_something_other_than_a_constant_makes_nothing_private
    lib = "module A\n  class B\n  end\n  self.private_constant(:B)\nend\n"

    assert_empty(faults(lib:, public: "module A\n  class B\n  end\nend\n", internal: ""))
  end

  def test_a_call_of_private_constant_with_no_names_or_no_symbols_makes_nothing_private
    lib = "module A\n  class B\n  end\n  private_constant\n  private_constant(*NAMES)\nend\n"

    assert_empty(faults(lib:, public: "module A\n  class B\n  end\nend\n", internal: ""))
  end

  def test_a_call_of_anything_else_makes_nothing_private
    lib = "module A\n  class B\n  end\n  public_constant(:B)\nend\n"

    assert_empty(faults(lib:, public: "module A\n  class B\n  end\nend\n", internal: ""))
  end

  def test_a_class_with_a_path_for_a_name_is_found_by_its_full_name
    lib = "class A::B\n  X = 1\n  private_constant(:X)\nend\n"

    assert_equal(
      ["sig/a.rbs:2: A::B::X is private, so its signature belongs under sig/_internal/"],
      faults(lib:, public: "class A::B\n  X: Integer\nend\n", internal: "class A::B\n  X: Integer\nend\n")
    )
  end
end
