# frozen_string_literal: true

require_relative("../../../test_helper")
require "tmpdir"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/runtime_process")

# Checks what a forked child does with the collector that its parent started,
# in processes of their own. A forked child can't use its parent's Ractors.
# Where the system has no fork, each program gets a `fork` whose child is a
# process of its own, in which the parent's collector is dead.
class ForkTest < Minitest::Test
  include RuntimeProcess

  parallelize_me!

  # Makes a hit in a Ractor while the parent loads, and forks a green rabbit
  # test's child that makes another, in a poka-yoke.
  GREEN_RABBIT_TEST = <<~RUBY
    require "pym/project_process/runtime"
    module PokaYokeMutation
      $stdout.sync = true
      recorder = ProjectProcess::Runtime::RECORDER
      Ractor.new { PokaYokeMutation::Active.hit(1) }.value
      recorder.drain
      pid = fork do
        ProjectProcess::Runtime.start_green_rabbit_test
        recorder.poka_yoke_started(:first)
        Ractor.new { PokaYokeMutation::Active.hit(2) }.value
        recorder.poka_yoke_finished(:passed)
        $stdout.puts([recorder.static.to_a, recorder.poka_yokes[:first].to_a].inspect)
        exit!(0)
      end
      Process.wait(pid)
    end
  RUBY

  # Forks a red rabbit test's child, which runs a poka-yoke with a hit.
  RED_RABBIT_TEST = <<~RUBY
    require "pym/project_process/runtime"
    module PokaYokeMutation
      $stdout.sync = true
      recorder = ProjectProcess::Runtime::RECORDER
      pid = fork do
        ProjectProcess::Runtime.activate_red_rabbit(9)
        recorder.poka_yoke_started(:first)
        PokaYokeMutation::Active.hit(3)
        recorder.poka_yoke_finished(:passed)
        $stdout.puts([PokaYokeMutation::Active.id, recorder.static.to_a, recorder.poka_yokes[:first].to_a].inspect)
        exit!(0)
      end
      Process.wait(pid)
    end
  RUBY
  # A poka-yoke in the green rabbit test forks a child, as
  # ActiveSupport::Testing::Isolation forks one for each test, and waits for
  # it. The child makes a hit, requires a file whose value it reaches while
  # the file loads, forks a child of its own that makes a hit, and ends with
  # exit!, as Rails' child does. A stand-in for the loader's hook says when
  # the file begins to load.
  FORKED_TEST = <<~RUBY
    require "pym/project_process/runtime"
    module PokaYokeMutation
      folder = ENV.fetch("PYM_FORK_FOLDER")
      late = File.join(folder, "late.rb")
      File.write(late, "LATE = (::PokaYokeMutation::Active.hit(5); 1)\n")
      hook = Module.new do
        define_method(:load_iseq) do |path|
          ::PokaYokeMutation::Active.load_began(path)
          nil
        end
      end
      RubyVM::InstructionSequence.singleton_class.prepend(hook)
      recorder = ProjectProcess::Runtime::RECORDER
      ProjectProcess::Runtime.record_forks(folder)
      recorder.poka_yoke_started(:first)
      Process.wait(fork do
        PokaYokeMutation::Active.hit(1)
        require late
        Process.wait(fork { PokaYokeMutation::Active.hit(2); exit!(0) })
        exit!(0)
      end)
      recorder.poka_yoke_finished(:passed)
      p [recorder.static.to_a, recorder.poka_yokes[:first].to_a.sort, recorder.loaded.include?(late), Dir.children(folder)]
    end
  RUBY
  private_constant(:GREEN_RABBIT_TEST, :FORKED_TEST, :RED_RABBIT_TEST)

  # The hit that a Ractor made while the parent loaded is in the static
  # bucket that the child inherits, and the child's own collector takes the
  # hit that a Ractor makes during its test.
  def test_a_forked_green_rabbit_test_starts_a_collector_of_its_own
    assert_equal("[[1], [2]]\n", run_forking_program(GREEN_RABBIT_TEST).first)
  end

  # The hits of a child that the test forked, and of that child's child,
  # land in the test's bucket, and a hit made while a file loads in the
  # child lands in the static bucket, by the child's own stack.
  def test_a_process_that_a_poka_yoke_forks_records_its_hits_for_the_poka_yoke
    Dir.mktmpdir("pym-forked-test-") do |folder|
      output = run_forking_program(FORKED_TEST, { PYM_FORK_FOLDER: folder }).first

      assert_equal("[[5], [1, 2], true, [\"late.rb\"]]\n", output)
    end
  end

  # The child records no hit and drains nothing, so the dead collector that
  # it inherited is never asked.
  def test_a_forked_red_rabbit_test_ignores_the_collector_its_parent_started
    assert_equal("[9, [], []]\n", run_forking_program(RED_RABBIT_TEST).first)
  end
end
