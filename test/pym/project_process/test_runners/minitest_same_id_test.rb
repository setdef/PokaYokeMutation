# frozen_string_literal: true

require_relative("../../../support/minitest_project")

module PokaYokeMutation
  # What the Minitest adapter does with two tests that have one class's name
  # and one method's name, as two describe blocks of one name with one it text
  # have, with small projects loaded into this process. Each project's classes
  # have names of their own, because every class stays defined here.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestSameIdTest < Minitest::Test
    include MinitestProject

    SPEC = "require \"minitest/spec\"\ndescribe(%<name>p) { it(%<text>p) { %<body>s } }\n"
    IN_ONE_FILE = { "test/twice_test.rb": format(SPEC, name: "Twice", text: "works", body: "pass") * 2 }.freeze
    IN_TWO_FILES = {
      "test/a_test.rb": format(SPEC, name: "Shared", text: "works", body: "pass"),
      "test/b_test.rb": format(SPEC, name: "Shared", text: "works", body: "flunk"),
    }.freeze
    SIBLINGS = {
      "test/a_test.rb": "require \"minitest/spec\"\ndescribe(\"Levy\") { it(\"adds\") { pass }; it(\"rounds\") { } }\n",
      "test/b_test.rb": format(SPEC, name: "Levy", text: "adds", body: "pass"),
    }.freeze
    OTHER_TEXTS = {
      "test/a_test.rb": format(SPEC, name: "Tax", text: "adds", body: "pass"),
      "test/b_test.rb": format(SPEC, name: "Tax", text: "rounds", body: "pass"),
    }.freeze
    # A method whose name ends in what the file of another test of its class
    # and method would add to that test's ID.
    LOOKALIKE = {
      "test/a_test.rb": format(SPEC, name: "Mimic", text: "works", body: "pass"),
      "test/b_test.rb": format(SPEC, name: "Mimic", text: "works", body: "pass"),
      "test/c_test.rb": format(SPEC, name: "Mimic", text: "works [test/b_test.rb]", body: "pass"),
    }.freeze
    WITHOUT_SOURCE = { "test/nowhere_test.rb": <<~RUBY }.freeze
      2.times do
        Class.new(Minitest::Test) do
          def self.name = "Nowhere"
          define_method(:test_hash, Kernel.instance_method(:hash))
        end
      end
    RUBY
    ONE_WITHOUT_SOURCE = { "test/partly_test.rb": <<~RUBY }.freeze
      Class.new(Minitest::Test) do
        def self.name = "Partly"
        define_method(:test_hash, Kernel.instance_method(:hash))
      end
      Class.new(Minitest::Test) do
        def self.name = "Partly"
        def test_hash = pass
      end
    RUBY
    private_constant(
      :IN_ONE_FILE, :IN_TWO_FILES, :LOOKALIKE, :ONE_WITHOUT_SOURCE, :OTHER_TEXTS, :SIBLINGS, :SPEC, :WITHOUT_SOURCE
    )

    def test_two_poka_yokes_in_two_files_each_have_their_file_in_their_id
      poka_yokes = of_class(loaded(IN_TWO_FILES), "Shared")

      assert_equal(
        [
          ["Shared#test_0001_works [test/a_test.rb]", "test_0001_works", "test/a_test.rb"],
          ["Shared#test_0001_works [test/b_test.rb]", "test_0001_works", "test/b_test.rb"],
        ],
        poka_yokes.map { |poka_yoke| [poka_yoke.id, poka_yoke.name, poka_yoke.file] }
      )
    end

    def test_each_of_two_poka_yokes_in_two_files_runs_by_its_id_as_the_poka_yoke_of_its_own_file
      runner = loaded(IN_TWO_FILES)
      results = run_ids(runner, "Shared#test_0001_works [test/b_test.rb]", "Shared#test_0001_works [test/a_test.rb]")

      assert_equal(%w[failed passed], results.map(&:status))
    end

    def test_only_the_poka_yokes_that_share_a_class_and_a_method_have_their_file_in_their_id
      ids = of_class(loaded(SIBLINGS), "Levy").map(&:id)

      assert_equal(
        ["Levy#test_0001_adds [test/a_test.rb]", "Levy#test_0002_rounds", "Levy#test_0001_adds [test/b_test.rb]"], ids
      )
    end

    def test_a_poka_yoke_with_no_file_keeps_its_id_beside_a_poka_yoke_with_a_file
      ids = of_class(loaded(ONE_WITHOUT_SOURCE), "Partly").map(&:id)

      assert_equal(["Partly#test_hash", "Partly#test_hash [test/partly_test.rb]"], ids)
    end

    def test_two_poka_yokes_in_one_file_raise_naming_the_id_and_the_file_once
      message = refusal(IN_ONE_FILE)

      assert_includes(message, 'Two poka-yokes have the ID "Twice#test_0001_works", in test/twice_test.rb.')
    end

    def test_the_message_says_that_minitest_runs_both_and_what_to_change
      message = refusal(IN_ONE_FILE)

      assert_includes(message, "Minitest runs both")
      assert_includes(message, "another name, or, in a describe block, change the text of one of the two it blocks")
    end

    def test_two_poka_yokes_with_no_source_raise_without_a_file
      assert_includes(refusal(WITHOUT_SOURCE), 'Two poka-yokes have the ID "Nowhere#test_hash". Minitest runs both')
    end

    def test_a_poka_yoke_whose_id_is_the_id_that_another_poka_yoke_gets_with_its_file_raises
      message = refusal(LOOKALIKE)

      assert_includes(
        message,
        'Two poka-yokes have the ID "Mimic#test_0001_works [test/b_test.rb]", in test/b_test.rb and'
      )
    end

    def test_describe_blocks_of_one_name_with_different_it_texts_keep_their_ids
      ids = of_class(loaded(OTHER_TEXTS), "Tax").map(&:id)

      assert_equal(["Tax#test_0001_adds", "Tax#test_0001_rounds"], ids)
    end

    # The tests of the classes named `name`, which leaves out the tests of this
    # suite that Minitest's list of classes holds while they run.
    private def of_class(runner, name)
      runner.load_poka_yokes.select { |poka_yoke| poka_yoke.id.start_with?("#{name}#") }
    end

    private def refusal(files)
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { loaded(files) }
      error.message
    end
  end
end
