# frozen_string_literal: true

require_relative("../../test_helper")
require "fileutils"
require "pym/orchestrator/instrumentation/result"
require "pym/orchestrator/red_rabbit_result"
require "pym/orchestrator/scope"
require "pym/shared_kernel/protocol/cache/contents"
require "pym/shared_kernel/verification/location"
require "pym/shared_kernel/verification/red_rabbit"
require "tmpdir"

module PokaYokeMutation
  # Checks which files and which red rabbits a target keeps of those in
  # scope.
  class ScopeTest < Minitest::Test
    Instrumentation = Orchestrator::Instrumentation
    RedRabbitResult = Orchestrator::RedRabbitResult
    Scope = Orchestrator::Scope
    private_constant(:Instrumentation, :RedRabbitResult, :Scope)

    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:RedRabbit)

    parallelize_me!
    TEXT = "def total(a, b)\n  a + b\nend\n"
    private_constant(:TEXT)

    def in_project
      Dir.mktmpdir do |root|
        %w[lib/cart.rb lib/tax/rate.rb app/shop.rb].each do |name|
          FileUtils.mkdir_p(File.join(root, File.dirname(name)))
          File.write(File.join(root, name), TEXT)
        end
        yield(File.realpath(root))
      end
    end

    def place(line, column)
      SharedKernel::Verification::Position.new(line:, column:)
    end

    def range(from, to)
      SharedKernel::Verification::Location.new(place(*from), place(*to))
    end

    def red_rabbit(id, file, start_offset, end_offset, replacement = "a - b")
      RedRabbit.new(id:, file:, construct_name: "ArithmeticOperator", start_offset:, end_offset:, replacement:)
    end

    # Two red rabbits on line 2 of each file: `a + b` (2:3 to 2:8), and `a`
    # (2:3 to 2:4), which a CompileError result holds.
    def result
      names = %w[lib/cart.rb app/shop.rb]
      Instrumentation::Result.new(
        cached: SharedKernel::Protocol::Cache::Contents.new(sources: {}, templates: {}),
        texts: names.to_h { |name| [name, TEXT] },
        paths: {},
        red_rabbits: names.each_with_index.map { |name, index| red_rabbit(index + 1, name, 18, 23) },
        unrun: names.map { |name| RedRabbitResult.unrun(red_rabbit(9, name, 18, 19, "b"), "CompileError") }
      )
    end

    def kept(target)
      limited = target.limit(result)
      [limited.red_rabbits.map(&:id), limited.unrun.map { |unrun| unrun.red_rabbit.file }]
    end

    def test_every_file_and_every_red_rabbit_stays_without_a_target
      names = %w[app/shop.rb lib/cart.rb]

      assert_equal([names, result], [Scope::EVERY.files(names), Scope::EVERY.limit(result)])
    end

    def test_a_folder_keeps_the_files_inside_it_by_a_path_from_the_root_or_a_whole_path
      in_project do |root|
        names = %w[app/shop.rb lib/cart.rb lib/tax/rate.rb]
        relative = Scope::Areas.new(root, [Scope::Area.new(place: "#{root}/lib", range: Scope::ANYWHERE)])
        whole = Scope::Areas.new(root, [Scope::Area.new(place: File.join(root, "lib", "tax"), range: Scope::ANYWHERE)])

        assert_equal(
          [%w[lib/cart.rb lib/tax/rate.rb], %w[lib/tax/rate.rb]],
          [relative.files(names), whole.files(names)]
        )
      end
    end

    def test_a_file_keeps_itself_and_no_file_whose_name_starts_with_its_own
      in_project do |root|
        area = Scope::Area.new(place: "#{root}/lib/cart", range: Scope::ANYWHERE)

        assert_empty(Scope::Areas.new(root, [area]).files(%w[lib/cart.rb]))
      end
    end

    def test_a_range_keeps_the_red_rabbits_whose_location_lies_within_it
      in_project do |root|
        within = Scope::Area.new(place: "#{root}/lib/cart.rb", range: range([2, 3], [2, 8]))
        overlaps = Scope::Area.new(place: "#{root}/app/shop.rb", range: range([2, 4], [3, 1]))

        assert_equal([[1], ["lib/cart.rb"]], kept(Scope::Areas.new(root, [within, overlaps])))
      end
    end

    def test_a_named_red_rabbit_is_kept_by_its_location_construct_name_and_replacement
      in_project do |root|
        named = Scope::Named.new(
          place: "#{root}/app/shop.rb",
          location: range([2, 3], [2, 8]),
          construct_name: "ArithmeticOperator",
          replacement: "a - b"
        )
        other = named.with(place: "#{root}/lib/cart.rb", replacement: "a * b")

        assert_equal([[2], []], kept(Scope::Areas.new(root, [named, other])))
      end
    end

    def test_a_place_beside_the_root_keeps_nothing_and_a_folder_around_it_keeps_everything
      in_project do |root|
        beside = Scope::Areas.new(root, [Scope::Area.new(place: "#{root}-other", range: Scope::ANYWHERE)])
        around = Scope::Areas.new(root, [Scope::Area.new(place: File.dirname(root), range: Scope::ANYWHERE)])

        assert_equal([[[], []], [[1, 2], %w[lib/cart.rb app/shop.rb]]], [kept(beside), kept(around)])
      end
    end
  end
end
