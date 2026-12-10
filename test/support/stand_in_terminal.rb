# frozen_string_literal: true

require_relative("../test_helper")

# Stands in for a terminal that a person types at: it says it is a terminal,
# and gives the lines it is given, one for each time it is asked, as a person
# presses Enter. A line that is an exception, such as Interrupt, is raised
# instead, as the system raises Ctrl-C at the program. After its last line it
# gives nothing, as a terminal does when its input ends.
class StandInTerminal
  attr_reader :asked

  # `meanwhile` is called with the number of the question each time it is
  # asked, before the answer comes, as a person might do something else first.
  def initialize(*lines, &meanwhile)
    @lines = lines
    @asked = 0
    @meanwhile = meanwhile
  end

  def tty?
    true
  end

  def gets
    @asked += 1
    @meanwhile&.call(@asked)
    line = @lines.shift
    raise(line) if line.is_a?(Exception)

    line && "#{line}\n"
  end
end
