# frozen_string_literal: true

require_relative("fixtures/lean_ruby")
require_relative("support/load_chains")
require_relative("support/load_probes")
require_relative("test_helper")
require "fileutils"
require "tmpdir"

# Checks that SimpleCov starts before any file from lib loads, whichever test
# file the test task loads first. The task loads the files in a random order,
# and a lib file loaded before SimpleCov starts counts as uncovered, which
# fails the coverage gate on some runs only.
#
# A file whose first statement is require_relative of another test file starts
# the same way that file does: it runs that file first, in the same fresh
# process, and SimpleCov is running by the time that file ends. So one probe of
# the file at the end of each such chain judges every file on the chain.
class LoadOrderTest < Minitest::Test
  parallelize_me!

  ROOT = File.expand_path("..", __dir__)
  # The probe ends where SimpleCov starts measuring, which is when Coverage
  # starts: a lib file that has loaded by then is one that SimpleCov never
  # measures, and no file that loads later can be. A file that never starts
  # Coverage fails the probe.
  PROBE = <<~RUBY
    require "coverage"
    Coverage.singleton_class.prepend(Module.new do
      def start(*)
        lib = File.join(Dir.pwd, "lib") + "/"
        exit!($LOADED_FEATURES.none? { |feature| feature.start_with?(lib) } ? 0 : 1)
      end
    end)
    require ARGV.fetch(0)
    exit!(1)
  RUBY
  PROBED = {
    late: "require \"loaded_by_a_test\"\nrequire \"simplecov\"\nSimpleCov.start\n",
    on_time: "require \"simplecov\"\nSimpleCov.start\nrequire \"loaded_by_a_test\"\n",
    never: "require \"loaded_by_a_test\"\n",
  }.freeze
  private_constant(:ROOT, :PROBE, :PROBED)

  def test_every_test_file_starts_simplecov_before_lib_loads
    anchors = LoadChains.new(paths_to_probe).anchors
    failed = LoadProbes.new(ROOT, PROBE).failed(anchors.values.uniq)
    late = anchors.filter_map { |path, anchor| path.delete_prefix("#{ROOT}/") if failed.include?(anchor) }

    assert_empty(late, "These files load a lib file before SimpleCov starts.")
  end

  def test_the_probe_succeeds_only_for_a_file_that_starts_simplecov_before_lib_loads
    Dir.mktmpdir("pym-probe-test-") do |folder|
      root = File.realpath(folder)
      pids = write_probed_files(root).transform_values { |path| start_probe(root, path) }
      succeeded = pids.transform_values { |pid| LoadProbes.wait(pid).last.success? }

      assert_equal({ late: false, on_time: true, never: false }, succeeded)
    end
  end

  private def write_probed_files(root)
    FileUtils.mkdir_p(File.join(root, "lib"))
    File.write(File.join(root, "lib", "loaded_by_a_test.rb"), "")
    PROBED.to_h { |name, source| [name, File.join(root, "#{name}.rb").tap { |path| File.write(path, source) }] }
  end

  private def start_probe(root, path)
    command = [*LeanRuby::COMMAND, "-Ilib", "-e", PROBE, path]
    environment = LockedGems.environment(%w[simplecov])
    Process.spawn(*LockedGems.unbundled(command, environment), chdir: root, in: File::NULL, out: File::NULL, err: File::NULL)
  end

  private def paths_to_probe
    paths = Dir.glob("test/**/*.rb", base: ROOT) - Dir.glob("test/fixtures/**/*", base: ROOT)
    paths.map { |path| File.join(ROOT, path) }
  end
end
