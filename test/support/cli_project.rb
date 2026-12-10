# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "pym/orchestrator/cli"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Runs the command in this process, in a project folder, with a pipeline that
  # records what it is given.
  module ::CLIProject
    # Stands in for the pipeline: records its call and returns a miss rate.
    class RecordingPipeline
      attr_reader :config, :color

      def initialize(miss_rate: nil, raises: nil)
        @miss_rate = miss_rate
        @raises = raises
      end

      def served(_stderr)
        nil
      end

      def call(config, _streams, color)
        @config = config
        @color = color
        raise(@raises) if @raises

        @miss_rate
      end
    end

    # The words, streams, and status of one run of the command, and the files
    # that the project's root held when it ended, each named relative to the
    # root and holding its text.
    Outcome = Data.define(:status, :out, :err, :pipeline, :files)
    private_constant(:Outcome)

    # Stands in for a stream that a user watches.
    class Terminal < StringIO
      def tty?
        true
      end
    end

    # Runs the command in a project folder that holds a `test/` folder and the
    # files and folders that `files` names: a name that ends in a slash is a
    # folder, and the text of any other is the text of a file. A value of
    # false leaves the name out, as `"test/": false` leaves out the `test/`
    # folder. `stdin` and `stdout` stand in for the streams of those names,
    # and are empty StringIOs unless given.
    def pym(*argv, files: {}, env: {}, pipeline: RecordingPipeline.new, **streams)
      Dir.mktmpdir do |root|
        project(root, files)
        err = StringIO.new
        stdout = streams.fetch(:stdout) { StringIO.new }
        stdin = streams.fetch(:stdin) { StringIO.new }
        settings = { stdin:, stdout:, stderr: err, env: env.transform_keys(&:to_s), pipeline:, root: }
        status = Orchestrator::CLI.call(argv, **settings)
        Outcome.new(status, stdout.string, err.string, pipeline, held(root))
      end
    end

    # Puts a `test/` folder in the root, and the files and folders that `files`
    # names, as `pym` describes them.
    private def project(root, files)
      wanted = { "test/": nil }.merge(files).reject { |_name, text| text == false }
      wanted.each { |name, text| place(File.join(root, name.to_s), text) }
    end

    private def held(root)
      Dir.glob("**/*", File::FNM_DOTMATCH, base: root).select { |name| File.file?(File.join(root, name)) }
        .to_h { |name| [name, File.read(File.join(root, name))] }
    end

    private def place(path, text)
      FileUtils.mkdir_p(text ? File.dirname(path) : path)
      File.write(path, text) if text
    end
  end
end
