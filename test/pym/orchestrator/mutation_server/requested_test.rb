# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/mutation_server/requested"
require "tmpdir"

module PokaYokeMutation
  # Checks what a request's `files`, ranges, and `mutants` aim at, and which
  # params the server refuses.
  class MutationServerRequestedTest < Minitest::Test
    parallelize_me!

    def in_project
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "lib"))
        File.write(File.join(root, "lib/cart.rb"), "")
        yield(File.realpath(root))
      end
    end

    def target(root, params)
      Orchestrator::MutationServer::Requested.new(params, root).target
    end

    def refused(root, params)
      target(root, params)

      flunk("No fault for #{params}")
    rescue Orchestrator::MutationServer::Fault => e
      [e.code, e.message]
    end

    def span(*numbers)
      start_line, start_column, end_line, end_column = numbers
      { start: { line: start_line, column: start_column }, end: { line: end_line, column: end_column } }
    end

    def location(*numbers)
      start_line, start_column, end_line, end_column = numbers
      SharedKernel::Verification::Location.new(
        SharedKernel::Verification::Position.new(start_line, start_column),
        SharedKernel::Verification::Position.new(end_line, end_column)
      )
    end

    def test_no_files_and_no_red_rabbits_aim_at_everything
      in_project { |root| assert_same(Orchestrator::Scope::EVERY, target(root, {})) }
    end

    def test_each_file_is_an_area_by_its_real_whole_path_and_its_range_or_anywhere
      in_project do |root|
        areas = target(root, { files: [{ path: "lib/cart.rb", range: span(1, 1, 2, 1) }, { path: "#{root}/lib/" }] })
        expected = [["#{root}/lib/cart.rb", location(1, 1, 2, 1)], ["#{root}/lib", Orchestrator::Scope::ANYWHERE]]

        assert_equal(expected, areas.areas.map { |area| [area.place, area.range] })
      end
    end

    def test_a_path_that_doesnt_exist_keeps_its_whole_path
      in_project do |root|
        assert_equal(["#{root}/gone.rb"], target(root, { files: [{ path: "gone.rb" }] }).areas.map(&:place))
      end
    end

    def test_red_rabbits_come_before_files_and_each_is_named_by_its_file_location_construct_name_and_replacement
      in_project do |root|
        red_rabbit = { id: "3", location: span(2, 3, 2, 8), mutatorName: "ArithmeticOperator", replacement: "a - b" }
        named = target(root, { files: [{ path: "lib/" }], mutants: { "lib/cart.rb": { mutants: [red_rabbit] } } }).areas
        expected = [location(2, 3, 2, 8), "ArithmeticOperator", "a - b"]

        assert_equal([["#{root}/lib/cart.rb", expected]], named.map { |part| [part.place, part.to_h.values.drop(1)] })
      end
    end

    WRONG = [
      { files: "lib" },
      { files: [{ range: { start: { line: 1, column: 1 }, end: { line: 1, column: 2 } } }] },
      { files: [{ path: "lib/cart.rb", range: { start: { line: 1, column: "1" }, end: { line: 1, column: 2 } } }] },
      { files: [{ path: "lib/cart.rb", range: { start: { line: 1, column: 1 } } }] },
      { files: [{ path: "lib/\0cart.rb" }] },
      { mutants: [] },
      { mutants: { "lib/cart.rb": { mutants: [{ location: { start: 1, end: 2 }, mutatorName: "X" }] } } },
      { mutants: { "lib/cart.rb": {} } },
      { mutants: { "lib/cart.rb": 1 } },
      { mutants: { "lib/cart.rb": { mutants: [1] } } },
      { files: ["lib/cart.rb"] },
      { files: [{ path: "lib/cart.rb", range: 5 }] },
    ].freeze
    private_constant(:WRONG)

    def test_params_of_the_wrong_kind_are_refused
      in_project do |root|
        WRONG.each { |params| assert_equal(-32_602, refused(root, params).first, params.inspect) }
      end
    end
  end
end
