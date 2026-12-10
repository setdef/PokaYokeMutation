# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/reporters/test_sources"
require "pym/shared_kernel/verification/poka_yoke"
require "tmpdir"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")

module PokaYokeMutation
  # Only Linux can make a file whose name isn't valid UTF-8, so File.binread stands in.
  #
  # This class runs serially because its tests replace `File.binread`, which every thread shares.
  class TestSourcesBytesTest < Minitest::Test
    include RuntimeProcess

    BROKEN = "lib/caf\xE9.rb".b
    PROGRAM = <<~RUBY
      require "pym/orchestrator/reporters/test_sources"
      require "pym/shared_kernel/verification/poka_yoke"
      module PokaYokeMutation
        test = SharedKernel::Verification::PokaYoke.new(id: "T", name: "t", file: "lib/caf\\xE9.rb".b, location: nil)
        p(Orchestrator::Reporters::TestSources.new("").read([test]))
      end
    RUBY
    # A locale whose encoding is ASCII, as on a computer where no locale is
    # set, under which Ruby reads its -e source as ASCII on Linux.
    ASCII_LOCALE = { LC_ALL: "C", LANG: "C" }.freeze
    private_constant(:BROKEN, :PROGRAM, :ASCII_LOCALE)

    Inside = Data.define do
      def contains?(_name)
        true
      end
    end
    private_constant(:Inside)

    def test_the_file_is_read_by_the_bytes_of_its_name_under_a_root_with_a_letter_outside_ascii
      read = []
      reader = -> (path) { (read << path) && +"x = 1\n" }
      poka_yoke = SharedKernel::Verification::PokaYoke.new(id: "T", name: "t", file: BROKEN, location: nil)
      texts = File.stub(:binread, reader) { Orchestrator::Reporters::TestSources.new("/rööt", boundary: Inside.new).read([poka_yoke]) }

      assert_equal(
        [["#{File.absolute_path('/rööt')}/".b + BROKEN], { BROKEN => "x = 1\n" }],
        [read.map(&:b), texts]
      )
    end

    def test_a_file_under_an_empty_root_in_a_working_directory_with_a_letter_outside_ascii_is_found_by_its_bytes
      Dir.mktmpdir do |parent|
        folder = File.join(parent, "rööt")
        Dir.mkdir(folder)

        assert_equal(["{}\n", []], run_program(PROGRAM, ASCII_LOCALE, gems: %w[prism], folder:))
      end
    end
  end
end
