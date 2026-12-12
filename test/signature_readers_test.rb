# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/signature_readers")

# Checks which of the gate's checks read the comment lines of a signature, and
# that SignatureReaders lists every Ruby file of the repository that names a
# signature and every check of the gate.
class SignatureReadersTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  SIGNATURE = "module A\n  # Says hello.\n  def hello: () -> String\nend\n"
  # Made-up signatures, in folders the repository doesn't have, since the same
  # test reads the strings of this one.
  SIGNATURES = %w[signatures/a.rbs signatures/inner/b.rbs].freeze
  private_constant(:ROOT, :SIGNATURE, :SIGNATURES)

  def alone?(after)
    SignatureReaders.comments_alone?(SIGNATURE, after)
  end

  def faults(source, path = "test/a_test.rb")
    SignatureReaders.faults([[path, source]], SIGNATURES)
  end

  def test_an_edited_comment_line_leaves_the_declarations_alone
    assert(alone?(SIGNATURE.sub("Says hello.", "Returns a greeting.")))
  end

  def test_an_added_comment_line_leaves_the_declarations_alone
    assert(alone?(SIGNATURE.sub("  # Says hello.\n", "  # Says hello.\n  #\n  # To anyone.\n")))
  end

  def test_a_removed_comment_line_leaves_the_declarations_alone
    assert(alone?(SIGNATURE.sub("  # Says hello.\n", "")))
  end

  def test_whitespace_around_a_declaration_leaves_it_alone
    assert(alone?(SIGNATURE.sub("  def hello: () -> String\n", "\n    def hello: ()  -> String\n")))
  end

  def test_a_changed_declaration_is_not_a_comment
    refute(alone?(SIGNATURE.sub("String", "Symbol")))
  end

  def test_a_comment_after_a_declaration_on_its_line_is_not_a_comment_line
    refute(alone?(SIGNATURE.sub("-> String", "-> String # untyped")))
  end

  def test_a_line_that_starts_with_a_hash_inside_an_annotation_is_not_a_comment
    before = "class A\n  %a{pure\n  # one}\n  def f: () -> void\nend\n"

    refute(SignatureReaders.comments_alone?(before, before.sub("one", "two")))
  end

  def test_the_checks_that_read_comment_lines
    assert_equal(%w[rubocop reuse:lint rdoc:coverage], SignatureReaders.comment_checks)
  end

  def test_every_check_of_the_gate_says_what_of_a_signature_it_reads
    default = File.read(File.join(ROOT, "Rakefile"))[/^task default: %w\[(.*?)\]/m, 1].to_s.split

    assert_equal(default, SignatureReaders::CHECKS.keys.map(&:to_s))
  end

  def test_an_unlisted_file_that_names_a_signature_is_a_fault
    assert_equal(
      [
"A string in test/a_test.rb names a signature or a folder of them, and SignatureReaders::FILES doesn't " \
  "list test/a_test.rb.",
],
      faults(%(File.read("signatures/a.rbs")))
    )
  end

  def test_a_folder_of_signatures_is_named_too
    assert_equal(1, faults(%(steep.signature("signatures/inner/"))).size)
  end

  def test_a_folder_that_holds_signatures_only_below_it_is_named_too
    assert_equal(1, faults(%(rubycritic("lib", "signatures/"))).size)
  end

  def test_a_word_without_a_slash_is_clear_since_it_is_as_often_a_method
    assert_empty(faults(%(source = "signatures { params(a: Integer) }")))
  end

  def test_a_pattern_that_matches_a_signature_is_named_too
    assert_equal(1, faults(%(Dir.glob("signatures/**/*.rbs"))).size)
  end

  def test_a_pattern_that_matches_no_signature_is_clear
    assert_empty(faults(%(Dir.glob("*.rbs"))))
  end

  def test_a_pattern_without_the_extension_is_clear
    assert_empty(faults(%(Dir.glob("signatures/**/*"))))
  end

  def test_a_path_to_no_signature_is_clear
    assert_empty(faults(%(File.read("signatures/missing.rbs"))))
  end

  def test_a_comment_is_clear
    assert_empty(faults(%(# Reads signatures/a.rbs.\nx = 1\n)))
  end

  # Signatures that count how many times anything lists the folders that hold
  # them, which the check needs once and not once for each Ruby file.
  class CountedSignatures < Array
    attr_reader :listed

    def initialize(*)
      super
      @listed = 0
    end

    def flat_map(...)
      @listed += 1
      super
    end
  end

  def test_the_folders_that_hold_signatures_are_listed_once_for_all_the_files
    signatures = CountedSignatures.new(SIGNATURES)
    sources = Array.new(3) { |index| ["test/a#{index}_test.rb", %(File.read("signatures/a.rbs"))] }

    SignatureReaders.faults(sources, signatures)

    assert_equal(1, signatures.listed)
  end

  def test_a_listed_file_that_names_no_signature_is_a_fault
    assert_equal(
      ["SignatureReaders::FILES lists Rakefile, whose strings name no signature or folder of them."],
      faults(%(task(:default)), "Rakefile")
    )
  end

  # The pairs of each Ruby file's path in the repository and its source.
  def repository_sources
    patterns = %w[
      Rakefile Steepfile *.gemspec exe/* lib/**/*.rb tasks/**/*.rb tasks/**/*.rake test/**/*.rb packaging/**/*.rb
    ]
    Dir.glob(patterns, base: ROOT).map { |path| [path, File.read(File.join(ROOT, path))] }
  end

  def test_every_ruby_file_that_names_a_signature_is_listed_and_every_listed_one_names_one
    sources = repository_sources
    signatures = SignatureReaders.files(-> (command) { IO.popen(command, chdir: ROOT, &:read) })

    assert_equal(
      [[], []],
      [SignatureReaders.faults(sources, signatures), SignatureReaders.listed - sources.map(&:first)]
    )
  end
end
