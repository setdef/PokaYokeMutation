# frozen_string_literal: true

require_relative("support/site_programs")
require_relative("test_helper")

# Each test holds for both ways of running the programs: the forks of one
# Ruby, where Ruby has fork, and a Ruby for each program.
class SiteProgramsTest < Minitest::Test
  parallelize_me!

  def ways
    [SitePrograms.new, SitePrograms.new(forks: false)]
  end

  # The results of +programs+ that the two ways give: one, if they agree.
  def results(programs)
    ways.to_h { |runs| [runs.results(programs), runs] }
      .keys
  end

  def test_a_program_sees_nothing_that_another_program_defined_or_left_to_run
    first = "$x = 1\nalias $y $x\ndef f = 1\nA = 1\nEND { p :end }\np [$y, f, A]\n"
    programs = [[first], ["p [$y, respond_to?(:f, true), defined?(A)]\n"]]

    assert_equal([[["[1, 1, 1]\n:end\n", "", 0], ["[nil, false, nil]\n", "", 0]]], results(programs))
  end

  def test_a_program_runs_as_the_main_file
    programs = [["p [__FILE__, $PROGRAM_NAME, __dir__ == Dir.pwd]\n"], ["p DATA.read\n__END__\ndata\n"]]
    expected = [["[\"case.rb\", \"case.rb\", true]\n", "", 0], ["\"data\\n\"\n", "", 0]]

    assert_equal([expected], results(programs))
  end

  def test_a_program_runs_with_the_red_rabbit_it_names_active_from_before_it_loads
    active = "p ::PokaYokeMutation::Active.id\n"
    programs = [[active, 2], [active], ["warn :w\nexit 3\n", 1]]

    assert_equal([[["2\n", "", 0], ["nil\n", "", 0], ["", "w\n", 3]]], results(programs))
  end

  def test_a_program_that_never_names_the_runtime_starts_without_it_where_each_program_has_a_ruby
    loaded = "p $LOADED_FEATURES.any? { |path| path.end_with?('pym/project_process/runtime.rb') }\n"
    programs = [[loaded], ["#{loaded}# ::PokaYokeMutation::Active\n"], [loaded, 1]]

    expected = [["false\n", "", 0], ["true\n", "", 0], ["true\n", "", 0]]

    assert_equal(expected, SitePrograms.new(forks: false).results(programs))
  end

  def test_a_program_that_raises_ends_as_a_ruby_ends_that_raises
    ways.each do |runs|
      output, errors, status = runs.results([["p 1\nraise 'gone'\n"]]).first

      assert_equal(["1\n", 1], [output, status])
      assert_match(/\Acase\.rb:2:in '[^']+': gone \(RuntimeError\)$/, errors)
    end
  end
end
