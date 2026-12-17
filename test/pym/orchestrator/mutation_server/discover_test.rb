# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/instrumentation/result"
require "pym/orchestrator/mutation_server/discover"
require "pym/orchestrator/red_rabbit_result"
require "pym/shared_kernel/generic/unsupported_error"
require "pym/shared_kernel/protocol/cache/contents"
require "pym/shared_kernel/verification/red_rabbit"
require "tmpdir"

module PokaYokeMutation
  # Checks what `discover` answers: each file's red rabbits, as the protocol's
  # `mutants`, where each is, and what it replaces, for the files and ranges of
  # the request.
  class MutationServerDiscoverTest < Minitest::Test
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:RedRabbit)

    parallelize_me!
    TEXT = "def total(a, b)\n  a + b\nend\n"
    private_constant(:TEXT)

    # Stands in for the runs: records the target, and gives the red rabbits that
    # it is given.
    class Runs
      attr_reader :target, :config

      def initialize(found)
        @found = found
      end

      def discover(config, target)
        @config = config
        @target = target
        @found
      end
    end

    # Stands in for the configuration.
    Configuration = Data.define(:root) do
      def read
        :config
      end
    end
    private_constant(:Configuration)

    def red_rabbit(id, file, replacement)
      RedRabbit.new(id:, file:, construct_name: "ArithmeticOperator", start_offset: 18, end_offset: 23, replacement:)
    end

    def found(name = "lib/cart.rb")
      Orchestrator::Instrumentation::Result.new(
        cached: SharedKernel::Protocol::Cache::Contents.new(sources: {}, templates: {}),
        texts: { name => TEXT },
        paths: {},
        red_rabbits: [red_rabbit(2, name, "a - b")],
        unrun: [Orchestrator::RedRabbitResult.unrun(red_rabbit(1, name, "a +"), "CompileError")]
      )
    end

    def discover(found, **params)
      runs = Runs.new(found)
      [Orchestrator::MutationServer::Discover.new(Configuration.new("/shop"), runs).call(params), runs]
    end

    def test_it_answers_with_every_red_rabbit_of_each_file_in_the_order_of_their_ids
      answer, runs = discover(found)
      red_rabbits = answer[:files].values.flat_map { |file| file[:mutants] }
      ids = red_rabbits.map { |red_rabbit| [red_rabbit[:id], red_rabbit[:replacement]] }

      assert_equal([%w[lib/cart.rb], [["1", "a +"], ["2", "a - b"]], :config], [answer[:files].keys, ids, runs.config])
    end

    def test_each_red_rabbit_has_its_construct_name_and_its_location_from_its_files_text
      red_rabbit = discover(found).first[:files].values.first[:mutants].first
      where = { start: { line: 2, column: 3 }, end: { line: 2, column: 8 } }

      assert_equal(["ArithmeticOperator", where], red_rabbit.values_at(:mutatorName, :location))
    end

    def test_with_no_files_the_target_is_every_file
      assert_same(Orchestrator::Scope::EVERY, discover(found).last.target)
    end

    def test_the_files_of_the_request_are_its_target
      _answer, runs = discover(found, files: [{ path: "lib/" }])

      assert_equal([File.absolute_path("lib", "/shop")], runs.target.areas.map(&:place))
    end

    def test_a_file_whose_name_isnt_utf8_stops_the_request_because_json_cant_name_it
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { discover(found("lib/caf\xE9.rb".b)) }

      assert_includes(error.message, 'lib/caf\\xE9.rb')
    end
  end
end
