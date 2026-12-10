# frozen_string_literal: true

require_relative("../test_helper")
require "pym/project_process/runtime"
require "tmpdir"

module PokaYokeMutation
  # What the loader's tests in this process share: a stand-in for
  # RubyVM::InstructionSequence, so this process loads its own files as usual and
  # coverage counts the hook's lines, and a cache of its own for each test,
  # which replaces PokaYokeMutation::ProjectProcess::Runtime::Loader::CACHE here.
  module ::LoaderStandIn
    WINDOWS = "\\"
    INSTRUMENTED = "/app/lib/invoice.rb"
    public_constant(:INSTRUMENTED, :WINDOWS)

    def iseq_class
      @iseq_class ||= Class.new
    end

    def folders
      @folders ||= []
    end

    def teardown
      folders.each { |folder| FileUtils.remove_entry(folder) }
    end

    def folder
      Dir.mktmpdir.tap { |made| folders << made }
    end

    # A stand-in for the TracePoint of the watch of evaluations, which counts
    # each time the watch starts and stops, so this process enables no
    # TracePoint.
    class Watch
      attr_reader :starts, :stops

      def initialize
        @starts = 0
        @stops = 0
      end

      def enable
        @starts += 1
      end

      def disable
        @stops += 1
      end
    end

    # What the watch hears of an evaluation, or of a load, which has no text.
    Trace = Data.define(:eval_script, :path, :lineno)
    public_constant(:Trace)

    def watch
      @watch ||= Watch.new
    end

    def install(paths = [INSTRUMENTED], separator = nil)
      directory = folder
      SharedKernel::Protocol::Cache.write(directory, paths.to_h { |path| [path, "\"instrumented\"\n"] })
      ProjectProcess::Runtime::Loader.install(directory, iseq_class, separator)
    end

    def rival
      Module.new do
        def load_iseq(_path)
          RubyVM::InstructionSequence.compile("\"rival\"\n")
        end
      end
    end

    # The error that the loading check raises for +features+.
    def refusal(features)
      assert_raises(ProjectProcess::Runtime::Loader::Error) { ProjectProcess::Runtime::Loader.check(features, iseq_class) }
    end

    def loaded(path)
      iseq_class.load_iseq(path)&.eval
    end

    # An instrumented file on disk, and its text.
    def discount
      path = File.join(folder, "discount.rb")
      File.write(path, "def self.rate(total) = (total >= 100) ? 10 : 0\n")
      [path, File.read(path)]
    end

    # The path of a new, empty file, and a spelling of it that isn't its real
    # path. Ruby resolves "..", as it resolves a symbolic link, which a test
    # can't make on Windows without the rights to.
    def two_spellings
      directory = folder
      Dir.mkdir(File.join(directory, "spec"))
      File.write(File.join(directory, "invoice.rb"), "")
      [File.realpath(File.join(directory, "invoice.rb")), File.join(directory, "spec", "..", "invoice.rb")]
    end
  end
end
