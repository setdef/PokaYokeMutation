# frozen_string_literal: true

module PokaYokeMutation
  # Runs each program that the arguments name, by the name of its file in this
  # folder and the ID of the red rabbit to make active in it, or an empty string
  # for none, in a fork of this process, which loaded the runtime as the program's
  # own Ruby would have. The program becomes case.rb, and the fork loads it under
  # the name that Ruby gives a main file, and writes its output to files named
  # after it. Prints each fork's exit status, one to a line, after the last fork
  # has ended, since a fork would also write what this process had not yet
  # written.
  statuses = ARGV.each_slice(2).map do |name, active|
    File.rename("#{name}.rb", "case.rb")
    pid = fork do
      $stdout.reopen("#{name}.out", "w")
      $stderr.reopen("#{name}.err", "w")
      $PROGRAM_NAME = "case.rb"
      ProjectProcess::Runtime.activate_red_rabbit(Integer(active, 10)) unless active.empty?
      load("case.rb")
    end
    Process.wait2(pid).last.exitstatus
  end
  puts(statuses)
end
