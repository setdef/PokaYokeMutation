# frozen_string_literal: true

require_relative "test_helper"
require "prism"

# CONTRIBUTING.md's Security section: a subprocess starts with an array of
# arguments, never a single string that a shell would parse. This reads every
# Ruby file that the project runs, the tasks included, and finds each call that
# starts a subprocess with one string.
class SubprocessArgumentsTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  STARTERS = %i[sh system spawn exec popen popen2 popen2e popen3 capture2 capture2e capture3].freeze
  STRINGS = [Prism::StringNode, Prism::InterpolatedStringNode].freeze
  private_constant(:ROOT, :STARTERS, :STRINGS)

  def test_no_file_starts_a_subprocess_with_a_single_string
    found = files.flat_map { |path| single_strings(Prism.parse_file(path).value).map { |line| "#{path}:#{line}" } }

    assert_empty(found, "These start a subprocess with a string that a shell parses")
  end

  def test_the_scan_finds_a_single_string_with_or_without_an_environment_before_it
    source = Prism.parse(<<~RUBY).value
      sh("bundle exec rake")
      system({ "A" => "1" }, "ls -l")
      Open3.capture3("ls \#{dir}", chdir: ".")
      `ls`
    RUBY

    assert_equal([1, 2, 3, 4], single_strings(source))
  end

  def test_the_scan_passes_an_array_of_arguments_and_names_that_start_nothing
    source = Prism.parse(<<~RUBY).value
      sh("bundle", "exec", "rake")
      system({ "A" => "1" }, "ls", "-l")
      system(*command)
      puts("bundle exec rake")
    RUBY

    assert_empty(single_strings(source))
  end

  private def files
    patterns = %w[Rakefile exe/* lib/**/*.rb tasks/**/*.rb tasks/**/*.rake]
    Dir.glob(patterns, base: ROOT).map { |path| File.join(ROOT, path) }
  end

  private def single_strings(node)
    own = starts_with_string?(node) ? [node.location.start_line] : []
    own + node.compact_child_nodes.flat_map { |child| single_strings(child) }
  end

  private def starts_with_string?(node)
    case node
    when Prism::XStringNode, Prism::InterpolatedXStringNode then true
    when Prism::CallNode then STARTERS.include?(node.name) && one_string?(node)
    else false
    end
  end

  private def one_string?(call)
    arguments = call.arguments&.arguments.to_a.grep_v(Prism::KeywordHashNode)
    arguments.shift if arguments.first.is_a?(Prism::HashNode)
    arguments.one? && STRINGS.include?(arguments.first.class)
  end
end
