# frozen_string_literal: true

require_relative("support/required_constants")
require_relative("test_helper")
require "fileutils"
require "tmpdir"

# Which constants a file mentions that the files it loads don't define, when
# the file that defines one is reached through a symbolic link.
class RequiredConstantsLinksTest < Minitest::Test
  parallelize_me!

  def setup
    super
    @folder = File.realpath(Dir.mktmpdir("pym-constants-links-test-"))
    @config = write("kept/config", "class Config; end\n")
  end

  def teardown
    FileUtils.remove_entry(@folder)
  end

  def write(name, source)
    path = File.join(@folder, "#{name}.rb")
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, source)
    path
  end

  def lacking(source)
    user = write("user", source)
    required = RequiredConstants.new([])
    [@config, user].each { |path| required.add(path) }
    required.missing_from(user)
  end

  def test_a_constant_is_not_missing_from_a_file_that_requires_a_symbolic_link_to_the_file_that_defines_it
    File.symlink(@config, File.join(@folder, "config.rb"))

    assert_empty(lacking("require_relative(\"config\")\nConfig.new\n"))
  end

  def test_a_constant_is_not_missing_from_a_file_that_requires_it_through_a_symbolic_link_to_its_folder
    File.symlink(File.dirname(@config), File.join(@folder, "links"))

    assert_empty(lacking("require_relative(\"links/config\")\nConfig.new\n"))
  end
end
