# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/run_report"
require "pym/project_process/runtime_red_rabbit_test"
require "stringio"

module PokaYokeMutation
  # How a runtime red rabbit's test heeds its hit limit, with a stand-in for the runtime, so this
  # process keeps its holder and its count.
  class RuntimeRedRabbitTestTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    def lines(runtime, limit, runner = ProjectSideStandIns::Runner.new)
      output = StringIO.new
      ProjectProcess::RuntimeRedRabbitTest.new(runner, sample_run(9).with(hit_limit: limit), runtime)
        .call(ProjectProcess::RunReport.new(output))
      output.string.lines.map { |line| JSON.parse(line, symbolize_names: true) }
    end

    def test_a_red_rabbit_test_gives_its_red_rabbit_its_hit_limit
      runtime = ProjectSideStandIns::Runtime.new
      lines(runtime, 500)

      assert_equal([9, 500], [runtime.active, runtime.hit_limit])
    end

    def test_a_red_rabbit_test_within_its_hit_limit_says_nothing_of_it
      said = lines(ProjectSideStandIns::Runtime.new, 500)

      assert_equal(%i[started finished], said.map { |line| line.keys.first })
    end

    def test_a_red_rabbit_test_past_its_hit_limit_says_how_often_the_code_ran
      said = lines(ProjectSideStandIns::Runtime.new(501), 500)

      assert_equal({ hits: 501, limit: 500 }, said.last[:hit_limit])
    end

    def test_the_hit_limit_ends_a_red_rabbit_test_whose_runner_lets_the_error_through
      runner = ProjectSideStandIns::Runner.new
      runner.define_singleton_method(:run) { |*, **| raise(ProjectProcess::Runtime::HitCount::Reached) }
      said = lines(ProjectSideStandIns::Runtime.new(501), 500, runner)

      assert_equal([{ hit_limit: { hits: 501, limit: 500 } }], said)
    end

    def test_a_red_rabbit_test_without_a_hit_limit_never_gives_one
      runtime = ProjectSideStandIns::Runtime.new(501)
      said = lines(runtime, nil)

      assert_equal([%i[started finished], nil], [said.map { |line| line.keys.first }, runtime.hit_limit])
    end
  end
end
