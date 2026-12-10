# frozen_string_literal: true

require_relative("../test_helper")

# Tells a test that a Ruby process of a run that it started works, which the
# files that the run makes don't tell while a process loads a large project on
# a busy computer. ChildRun gives every process of such a run a RUBYOPT that
# requires PROGRAM, a RUBYLIB that has the folder where PROGRAM is, and a
# folder to write in. RUBYOPT has the name of PROGRAM and not its path, because
# Ruby splits RUBYOPT on spaces and the system's temporary folder can have
# one, and it splits RUBYLIB on the separator of paths. Every half second, a process
# writes the CPU time it has used to a file of its own there, if that grew by
# 20 milliseconds since the last write. A process that waits, or has stopped,
# uses little and writes next to nothing (Windows adds CPU time in steps of
# about 16 milliseconds, so a process that waits can gain two and write), and
# a busy computer slows a process that works without stopping it. The program
# loads no gem and none of the project's code, because it runs in processes
# that start without RubyGems too.
module Heartbeat
  FOLDER = "PYM_TEST_HEARTBEATS"
  NAME = "pym_test_heartbeat"
  PROGRAM = <<~RUBY.freeze
    folder = ENV.fetch("#{FOLDER}", nil)
    if folder
      path = File.join(folder, "beat-\#{Process.pid}")
      Thread.new do
        last = 0.0
        loop do
          sleep(0.5)
          used = Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
          next if used - last < 0.02

          File.write(path, used.to_s)
          last = used
        rescue SystemCallError
          next
        end
      end
    end
  RUBY
  public_constant(:FOLDER, :NAME, :PROGRAM)

  # The variables that give each Ruby process of a run the heartbeat, which
  # writes in +folder+ and has its program in a file there.
  def self.variables(folder)
    File.write(File.join(folder, "#{NAME}.rb"), PROGRAM)
    { RUBYOPT: "-r#{NAME}", RUBYLIB: folder }.transform_keys(&:to_s).merge(FOLDER => folder)
  end
end
