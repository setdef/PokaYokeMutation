# frozen_string_literal: true

# The program that `EndToEndSignalTest` runs where the system has no process
# groups to signal, and that `EndToEndIncrementalStopTest` runs on every
# system, and `rake test` doesn't load. It stands in for a terminal: it starts
# the command that its arguments after the project's folder give (`pym
# verify`), waits until a process of the project's has written its ID to the file
# `loading`, types Ctrl-C at its terminal, and writes the file `outcome`, with
# a JSON array: the command's exit status, or `running` if it didn't end
# within the time allowed, whether it wrote that a signal stopped it, and
# whether the process that wrote `loading` still runs. What the command wrote
# to standard error is in the file `stderr`.
require "json"
require_relative "../polling"
require_relative "terminal"

ROOT, *COMMAND = ARGV
SECONDS = 60
LOADING = File.join(ROOT, "loading")

# What the host asks of the processes it started.
module Processes
  def self.running?(pid)
    Process.kill(0, pid)
    true
  rescue Errno::ESRCH
    false
  end
end

TERMINAL.open
pid = Process.spawn(*COMMAND, chdir: ROOT, out: File::NULL, err: File.join(ROOT, "stderr"))
loaded = -> { Integer(File.read(LOADING)) if File.exist?(LOADING) && !File.empty?(LOADING) }
loading = Polling.within(SECONDS, &loaded)
TERMINAL.ctrl_c([pid, loading].compact)
ended = Polling.within(SECONDS) { Process.wait2(pid, Process::WNOHANG) }
status = ended&.last
sleep(1)
stopped = File.read(File.join(ROOT, "stderr")).include?("Stopped by INT.")
File.write(
  File.join(ROOT, "outcome"),
  JSON.generate([status ? status.exitstatus : "running", stopped, loading ? Processes.running?(loading) : "never"])
)
Process.kill(:KILL, pid) unless status
Process.kill(:KILL, loading) if loading && Processes.running?(loading)
