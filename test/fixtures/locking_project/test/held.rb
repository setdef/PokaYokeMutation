# frozen_string_literal: true

# A lock that the process holds for as long as it runs, on a file named after
# it, so that a test elsewhere learns from the lock whether it still runs:
# the system lets the lock go as the process ends, however it ends.
class Held
  def self.in(folder)
    new(File.open(File.join(folder, Process.pid.to_s), "w"))
  end

  def initialize(file)
    @file = file
    @file.flock(File::LOCK_EX)
  end
end
