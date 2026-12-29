# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/cli/verify/ruby_lookup"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # Which Ruby is the project's when the environment doesn't name one: the
  # one that says so when `ruby` starts by name in the project's root. A
  # version manager's `ruby` is a script, so a stand-in for one is a shell
  # script, and on Windows a batch file, both in one folder on every system.
  class RubyLookupTest < Minitest::Test
    RubyLookup = Orchestrator::CLI::Verify::RubyLookup
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    RubyError = SharedKernel::Verification::Project::RubyError
    BY_HAND = "set PYM_PROJECT_RUBY to its path and PYM_PROJECT_RUBY_VERSION to its version."
    NOT_FOUND = "pym can't run your project's poka-yokes, because there is no `ruby` on the PATH. " \
      "Put the Ruby that runs them on the PATH, or #{BY_HAND}".freeze
    NO_ANSWER = "pym can't run your project's poka-yokes, because the `ruby` on the PATH fails in your project's " \
      "folder. Run `ruby --version` there until it prints a version, or #{BY_HAND}".freeze
    # Writes the file named .chosen of the folder where it starts.
    CHOOSER = ["#!/bin/sh\nwhile IFS= read -r line; do echo \"$line\"; done < .chosen\n", "@type .chosen\r\n"].freeze
    REFUSER = ["#!/bin/sh\necho 'not installed' >&2\nexit 3\n", "@echo not installed>&2\r\n@exit /b 3\r\n"].freeze
    private_constant(:RubyLookup, :ProjectRuby, :RubyError, :BY_HAND, :NOT_FOUND, :NO_ANSWER, :CHOOSER, :REFUSER)

    parallelize_me!

    def test_the_ruby_that_the_path_finds_gives_its_path_and_version
      Dir.mktmpdir("pym-lookup-") do |root|
        found = RubyLookup.new(root, RbConfig::CONFIG["bindir"]).call

        assert_equal(ProjectRuby.new(path: RbConfig.ruby, version: RUBY_VERSION), found)
      end
    end

    def test_a_version_managers_program_chooses_by_the_projects_folder
      assert_equal(ProjectRuby.new(path: "/opt/4.0/bin/ruby", version: "4.0.2"), chosen("/opt/4.0/bin/ruby\n4.0.2\n"))
    end

    def test_lines_that_a_version_managers_program_writes_first_are_left_out
      assert_equal("/opt/4.0/bin/ruby", chosen("Choosing a Ruby\n/opt/4.0/bin/ruby\n4.0.2\n").path)
    end

    def test_a_path_that_finds_no_ruby_stops_with_what_to_do
      Dir.mktmpdir("pym-lookup-") do |root|
        assert_equal(
          NOT_FOUND,
          assert_raises(RubyError) { RubyLookup.new(root, root).call }
          .message
        )
      end
    end

    def test_a_ruby_that_fails_stops_with_what_it_said
      with_program(REFUSER) do |root, path|
        error = assert_raises(RubyError) { RubyLookup.new(root, path).call }

        assert_equal("#{NO_ANSWER}\nnot installed", error.message)
      end
    end

    def test_a_ruby_that_answers_something_else_stops_with_what_to_do
      ["\n", "ruby 4.0.2\n", "/opt/ruby\nfour\n"].each do |said|
        error = assert_raises(RubyError, said) { chosen(said) }

        assert_equal(NO_ANSWER, error.message)
      end
    end

    def test_a_ruby_that_the_system_cant_start_stops_with_what_the_system_said
      capture = -> (*, **) { raise(Errno::EACCES, "ruby") }
      error = assert_raises(RubyError) { RubyLookup.new("/project", "/usr/bin", capture:).call }

      assert_equal("#{NO_ANSWER}\n#{Errno::EACCES.new('ruby').message}", error.message)
    end

    private def chosen(answer)
      with_program(CHOOSER) do |root, path|
        File.binwrite(File.join(root, ".chosen"), answer)
        RubyLookup.new(root, path).call
      end
    end

    # Yields a project's root, and a folder with the program as `ruby`.
    private def with_program(texts)
      Dir.mktmpdir("pym-lookup-") do |folder|
        root, path = %w[root path].map { |name| File.join(folder, name).tap { |made| Dir.mkdir(made) } }
        %w[ruby ruby.cmd].zip(texts) do |name, text|
          File.binwrite(File.join(path, name), text)
          File.chmod(0o755, File.join(path, name))
        end
        yield(root, path)
      end
    end
  end
end
