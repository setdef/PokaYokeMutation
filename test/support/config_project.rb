# frozen_string_literal: true

require_relative("../test_helper")
require_relative("kdl_files")
require "etc"
require "fileutils"
require "pym/orchestrator/configure"
require "tmpdir"

module PokaYokeMutation
  # Builds a project folder in a temporary place and runs Configure on it, so
  # that the tests of Configure read real files.
  module ::ConfigProject
    include ::KdlFiles

    # The path of the configuration file, relative to the project's root.
    KDL = ".config/pym/config.kdl"
    public_constant(:KDL)

    # The files of a project whose configuration file is `text`.
    def kdl_config(text)
      { KDL => text }
    end

    # The files of a project whose configuration file holds `options`, nested
    # Hashes keyed by the options' names as Config::OPTIONS spells them.
    def kdl_options(options)
      kdl_config(kdl_text(options))
    end

    # Configures a project that has the files, and a test/ folder unless the
    # files say otherwise. A name that ends in a slash is a folder, and its
    # value is nil.
    def configure(files = {}, **)
      configure_exactly({ "test/": nil }.merge(files), **)
    end

    def configure_exactly(files = {}, processors: Etc.nprocessors, **arguments)
      Dir.mktmpdir do |root|
        files.each do |name, text|
          path = File.join(root, name.to_s)
          FileUtils.mkdir_p(File.dirname(path))
          text ? File.write(path, text) : FileUtils.mkdir_p(path)
        end
        Orchestrator::Configure.new(processors:).call(root:, **arguments)
      end
    end

    def refusal(files = {}, **)
      assert_raises(Orchestrator::Configure::Error) { configure(files, **) }
        .message
    end

    def refusal_exactly(files = {}, **)
      assert_raises(Orchestrator::Configure::Error) { configure_exactly(files, **) }
        .message
    end
  end
end
