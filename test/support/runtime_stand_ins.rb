# frozen_string_literal: true

require_relative("../test_helper")

# Stand-ins for what the runtime's code drives, so its tests run in this
# process on every system.
module RuntimeStandIns
  # Stands in for Process: returns +pid+ from each _fork, as Process._fork
  # returns 0 in the child and the child's process ID in the parent.
  class Forks
    def initialize(pid)
      @pid = pid
    end

    def _fork
      @pid
    end
  end

  # A collector that hands over the messages queued in it.
  Queued = Struct.new(:messages) do
    def drain
      messages.slice!(0..)
    end
  end
  public_constant(:Forks, :Queued)
end
