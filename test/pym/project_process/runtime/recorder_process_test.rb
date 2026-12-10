# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")

module PokaYokeMutation
  # Checks the hit recorder in a process of its own, as a green rabbit test uses
  # it: hits from other Ractors, and a file that first loads inside a poka-yoke.
  class RecorderProcessTest < Minitest::Test
    include RuntimeProcess

    parallelize_me!

    # Makes hits from other Ractors before, during, and between two tests, and
    # prints the buckets.
    RACTORS = <<~RUBY
      require "pym/project_process/runtime"
      module PokaYokeMutation
        recorder = ProjectProcess::Runtime::RECORDER
        Ractor.new { PokaYokeMutation::Active.hit(1) }.value
        recorder.poka_yoke_started(:first)
        Ractor.new { PokaYokeMutation::Active.hit(2); PokaYokeMutation::Active.load_began("/app/lib/invoice.rb") }.value
        recorder.poka_yoke_finished(:passed)
        Ractor.new { PokaYokeMutation::Active.hit(3) }.value
        recorder.poka_yoke_started(:second)
        recorder.poka_yoke_finished(:passed)
        p [recorder.static.to_a.sort, recorder.poka_yokes.transform_values(&:to_a), recorder.loaded.to_a]
      end
    RUBY

    # Requires two files inside a test: one that a stand-in for the loader's
    # hook compiles, and one that Ruby compiles. Each sets a constant while it
    # loads, and defines a method that the test then calls.
    FILES = <<~RUBY
      require "fileutils"
      require "pym/project_process/runtime"
      require "tmpdir"
      module PokaYokeMutation
        folder = Dir.mktmpdir
        at_exit { FileUtils.remove_entry(folder) }
        invoice_path = File.join(folder, "invoice.rb")
        tax_path = File.join(folder, "tax.rb")
        File.write(invoice_path, "RATE = (::PokaYokeMutation::Active.hit(1); 2)\\ndef total = (::PokaYokeMutation::Active.hit(2); RATE * 3)\\n")
        File.write(tax_path, "TAX = (::PokaYokeMutation::Active.hit(3); 1)\\ndef tax = (::PokaYokeMutation::Active.hit(4); TAX)\\n")
        hook = Module.new do
          define_method(:load_iseq) do |path|
            ::PokaYokeMutation::Active.load_began(path)
            RubyVM::InstructionSequence.compile(File.read(path), path, path) if path == invoice_path
          end
        end
        RubyVM::InstructionSequence.singleton_class.prepend(hook)
        recorder = ProjectProcess::Runtime::RECORDER
        recorder.poka_yoke_started(:first)
        require invoice_path
        require tax_path
        total + tax
        recorder.poka_yoke_finished(:passed)
        p [recorder.static.to_a.sort, recorder.poka_yokes[:first].to_a.sort, recorder.loaded.superset?(Set[invoice_path, tax_path])]
      end
    RUBY

    private_constant(:FILES, :RACTORS)

    def test_a_hit_from_another_ractor_lands_in_the_bucket_current_when_it_is_drained
      expected = [[1, 3], { first: [2], second: [] }, ["/app/lib/invoice.rb"]].inspect

      assert_equal("#{expected}\n", run_program(RACTORS).first)
    end

    def test_a_hit_while_a_file_first_loads_inside_a_poka_yoke_is_static
      assert_equal(["[[1, 3], [2, 4], true]\n", []], run_program(FILES))
    end

    def test_the_files_program_leaves_no_folder_behind
      Dir.mktmpdir("pym-green-rabbit-test-") do |temporary|
        run_program(FILES, { TMPDIR: temporary, TMP: temporary, TEMP: temporary })

        assert_empty(Dir.children(temporary))
      end
    end
  end
end
