# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require_relative("run_limits")
require "etc"
require "rbconfig"

# Probes each file in a fresh process of its own, and says which files failed
# the probe. A probe fails unless its process exits with success: one that a
# signal ended didn't pass.
#
# A process looks for each file that it requires in every folder of its load
# path, and on Windows each look is slow, so a probe takes longer the more
# gems its load path holds. A probe starts with the gems of SimpleCov alone,
# which most files need before they start it. A file may require any other
# gem of the bundle first, so a probe that fails runs again with every gem
# of the bundle, and has failed only if it fails again.
#
# A wait for a probe has no bound of the test's, which a busy computer takes
# long to start the probes within: the wait fails once the oldest probe
# still runs the stalled seconds after the one before it ended, and the
# probes still running end.
class LoadProbes
  # The status of the process that +pid+ names, once it has ended. The wait
  # has no bound of the test's (see TimeBound.unbounded), and fails once
  # +stalled+ seconds pass.
  def self.wait(pid, process = Process, stalled: RunLimits::STALLED_SECONDS)
    message = "A probe was still running #{stalled} seconds after the one before it ended."
    TimeBound.unbounded { TimeBound.limit(stalled, message) { process.wait2(pid) } }
  end

  def initialize(root, script, process = Process, stalled: RunLimits::STALLED_SECONDS)
    @root = root
    @script = script
    @process = process
    @stalled = stalled
    @starting = LockedGems.environment(%w[simplecov])
    # A test file requires the gems of the whole bundle, at the versions that it locks.
    @environment = LockedGems.environment(Gem.loaded_specs.keys)
  end

  def failed(paths)
    failing(failing(paths, @starting), @environment)
  end

  private def failing(paths, environment)
    results = probe_all(paths, environment)
    results.keys.reject { |path| results[path].eql?(true) }
  end

  # Runs one probe process per path, at most one per processor at a time, and
  # returns every result before the caller judges any. Each wait is on the
  # oldest probe, so it never reaps a process this test didn't start.
  private def probe_all(paths, environment)
    running = []
    results = {}
    paths.each do |path|
      collect(running, results) if running.size >= Etc.nprocessors
      running << [path, start_probe(path, environment)]
    end
    collect(running, results) until running.empty?
    results
  ensure
    running.each { |probe| end_probe(probe.last) }
  end

  private def start_probe(path, environment)
    command = [RbConfig.ruby, "-Ilib", "-Itest", "-e", @script, path]
    @process.spawn(*LockedGems.unbundled(command, environment), chdir: @root, in: File::NULL, out: File::NULL, err: File::NULL)
  end

  private def collect(running, results)
    path, pid = running.first
    results[path] = ended(pid).last.success?
    running.shift
  end

  private def ended(pid)
    self.class.wait(pid, @process, stalled: @stalled)
  end

  private def end_probe(pid)
    @process.kill(:KILL, pid)
    @process.wait2(pid)
  rescue Errno::ESRCH, Errno::EPERM
    nil
  end
end
