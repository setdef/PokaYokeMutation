# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"
require "tmpdir"

# Writes text to a file in a temporary folder, for the tests of the adapters
# that read configuration files, and files to a project's folder, for the
# tests of finding them.
module ConfigFiles
  def in_file(text)
    Dir.mktmpdir do |dir|
      path = File.join(dir, "pym.config")
      File.write(path, text)
      yield(path)
    end
  end

  # Yields the root of a project that has the files, by their paths relative
  # to it. A name that ends in a slash is a folder, and its value is nil.
  def in_project(files = {})
    Dir.mktmpdir do |root|
      files.each do |name, text|
        path = File.join(root, name.to_s)
        FileUtils.mkdir_p(File.dirname(path))
        text ? File.write(path, text) : FileUtils.mkdir_p(path)
      end
      yield(root)
    end
  end
end
