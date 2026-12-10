# frozen_string_literal: true

require_relative("../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/instrumenter"
require_relative("plain_red_rabbits")
require_relative("pooled_instrumenting")
require_relative("site_programs")
require_relative("switched_nodes")

module PokaYokeMutation
  # The instrumented file with no red rabbit active must print what the original prints,
  # and with each red rabbit active, what its plain red rabbit prints: the original with
  # the node that the switch wraps replaced by the red rabbit's text in parentheses, which is
  # what the switch runs. SitePrograms runs each program.
  module ::SiteCase
    include PlainRedRabbits
    include PooledInstrumenting
    include SwitchedNodes

    def self.included(test_class)
      test_class.parallelize_me!
    end

    # Checks the kind of site in +source+ with one red rabbit for each of +edits+.
    # Each edit is a needle, the text that replaces it, and which occurrence of
    # the needle to replace, counted from 0. Every red rabbit's switch must wrap
    # a node of the class +holder+, the node that the site's row in the
    # placement table names, so that a switch on another node fails even when
    # the program prints the same. With +warnings+ false, what the programs write
    # to standard error doesn't count, for a site where Ruby warns once for each
    # branch of the switch, as the placement design's traps say.
    def assert_site(source, *edits, holder:, warnings: true)
      red_rabbits = edits.each_with_index.map { |edit, index| site_red_rabbit(source, index + 1, *edit) }
      result = instrumented(source, red_rabbits)

      assert_empty(result.skipped)
      assert_equal(source.count("\n"), result.source.count("\n"), "The instrumented source has other lines.")
      red_rabbits.each { |red_rabbit| assert_switch_wraps(holder, result.source, red_rabbit) }
      assert_runs_like_its_red_rabbits(source, result.source, red_rabbits, holder:, warnings:)
    end

    def assert_switch_wraps(holder, instrumented, red_rabbit)
      id = red_rabbit.id

      assert_instance_of(holder, switched_node(instrumented, id), "The node that red rabbit #{id}'s switch wraps.")
    end

    def assert_runs_like_its_red_rabbits(source, instrumented, red_rabbits, holder:, warnings: true)
      pairs = red_rabbits.flat_map { |each| [[plain_red_rabbit(source, each, holder)], [instrumented, each.id]] }
      original, unswitched, *runs = run_programs([[source], [instrumented], *pairs], warnings:)

      assert_equal(original, unswitched, "With no red rabbit active:\n#{instrumented}")
      red_rabbits.zip(runs.each_slice(2)) do |red_rabbit, (plain, switched)|
        refute_equal(original, plain, "Mutant #{red_rabbit.id} changes nothing that the program shows.")
        assert_equal(plain, switched, "With red rabbit #{red_rabbit.id} active:\n#{instrumented}")
      end
    end

    # What each of +programs+, a source and the red rabbit to make active in it,
    # shows: what it writes to standard output and its exit status, and with
    # +warnings+, what it writes to standard error too.
    def run_programs(programs, warnings: true)
      SitePrograms.new.results(programs).map { |result| shown(result, warnings) }
    end

    def instrument(source, *edits)
      red_rabbits = edits.each_with_index.map { |edit, index| site_red_rabbit(source, index + 1, *edit) }
      instrumented(source, red_rabbits)
    end

    def skips(result)
      result.skipped.map { |skip| [skip.red_rabbit.id, skip.reason] }
    end

    def site_red_rabbit(source, id, needle, replacement, occurrence = 0)
      bytes = source.b
      start_offset = occurrence.succ.times.reduce(-1) { |acc, _elem| bytes.index(needle.b, acc + 1) }
      SharedKernel::Verification::RedRabbit.new(
        id:,
        file: "case.rb",
        construct_name: "Case",
        start_offset:,
        end_offset: start_offset + needle.bytesize,
        replacement:
      )
    end

    def run_ruby(folder, source, active = nil, hits: nil, warnings: true)
      shown(SitePrograms.new.alone(folder, source, active, hits:), warnings)
    end

    def shown(result, warnings)
      output, errors, status = result
      warnings ? [output, errors, status] : [output, status]
    end
  end
end
