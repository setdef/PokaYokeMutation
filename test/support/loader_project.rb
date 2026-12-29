# frozen_string_literal: true

require_relative("../test_helper")
require "pym/shared_kernel/protocol/cache"
require "tmpdir"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("runtime_process")

module PokaYokeMutation
  # What the tests of the loader in processes of their own share: a project in
  # a new folder, the cache of its instrumented source, and the start of a
  # program that installs the loader on RubyVM::InstructionSequence, and
  # starts its watch of evaluations, before anything of the project's loads.
  module ::LoaderProject
    include RuntimeProcess

    # Runs the loading check, and prints "checked", or the last line of its
    # error's message, which names the module ahead of the hook.
    CHECK = <<~RUBY
      module PokaYokeMutation
        begin
          ProjectProcess::Runtime::Loader.check
          puts "checked"
        rescue ProjectProcess::Runtime::Loader::Error => error
          puts error.message.lines.last
        end
      end
    RUBY
    public_constant(:CHECK)

    # The project's files, as written, and as instrumented.
    FILES = {
      "invoice.rb": "TOTAL = :original\nFILE = __FILE__\nrequire_relative \"line\"\n",
      "line.rb": "LINE = :original\n",
      "receipt.rb": "RECEIPT = :original\n",
      "tally.rb": "Thread.current[:tally] = :original\n",
      "note.rb": "puts(:original)\n",
    }.freeze
    INSTRUMENTED = {
      "invoice.rb": "TOTAL = :instrumented\nFILE = __FILE__\nrequire_relative \"line\"\n",
      "line.rb": "LINE = :instrumented\n",
      "tally.rb": "Thread.current[:tally] = :instrumented\n",
      "note.rb": "puts(:instrumented)\n",
    }.freeze
    public_constant(:FILES, :INSTRUMENTED)

    def folders
      @folders ||= []
    end

    def teardown
      folders.each { |folder| FileUtils.remove_entry(folder) }
    end

    def folder
      Dir.mktmpdir.tap { |made| folders << made }
    end

    def project(files, instrumented)
      lib = File.join(folder, "lib")
      files.each do |path, source|
        FileUtils.mkdir_p(File.dirname(File.join(lib, path.to_s)))
        File.write(File.join(lib, path.to_s), source)
      end
      cache = folder
      sources = instrumented.to_h { |path, source| [File.join(lib, path.to_s), source] }
      SharedKernel::Protocol::Cache.write(cache, sources)
      [lib, cache]
    end

    def installed(lib, cache)
      <<~RUBY
        require "pym/project_process/runtime"
        module PokaYokeMutation
          ProjectProcess::Runtime::Loader.install(#{cache.inspect})
          ProjectProcess::Runtime::Loader.watch
          $LOAD_PATH.unshift(#{lib.inspect})
        end
      RUBY
    end
  end
end
