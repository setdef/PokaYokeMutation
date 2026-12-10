# frozen_string_literal: true

require_relative("../test_helper")
require "fileutils"

# Lays the files of a project into a folder. A project can be several folders
# of test/fixtures, each copied over the ones before it, or a Hash of the
# files that a test writes, each a path in the project and its source. An
# Array can hold folders and Hashes together, laid down in order.
module ProjectFiles
  FIXTURES = File.expand_path("../fixtures", __dir__)
  private_constant(:FIXTURES)

  # The parts of a +project+, in the order they are laid down.
  def self.parts(project)
    project.is_a?(Array) ? project : [project]
  end

  def self.lay_down(root, project)
    parts(project).each do |part|
      part.is_a?(Hash) ? write(root, part) : FileUtils.cp_r(File.join(FIXTURES, part, "."), root)
    end
  end

  def self.write(root, files)
    files.each do |path, source|
      file = File.join(root, path.to_s)
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, source)
    end
  end
  private_class_method(:write)
end
