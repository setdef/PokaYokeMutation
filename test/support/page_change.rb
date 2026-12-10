# frozen_string_literal: true

require_relative("../test_helper")

# A change that a page's `diff` block shows a learner making to a file of a
# copy of an example: the lines that start with a space or a "-" are in the
# file that its "+++" line names, and the lines that start with a space or a
# "+" take their place. A file that doesn't hold the lines raises, so a page
# whose change no longer fits its example fails the test that reads it.
class PageChange
  def initialize(diff)
    path, *@lines = diff.lines
    @path = path.delete_prefix("+++ ").chomp
  end

  # Makes the change in the copy at +root+.
  def make(root)
    file = File.join(root, @path)
    text = File.read(file)
    before = side("+")
    raise(ArgumentError, "#{file} doesn't hold the lines that the change replaces.") unless text.include?(before)

    File.write(file, text.sub(before) { side("-") })
  end

  # The lines without those marked +other+, and without their marks.
  private def side(other)
    kept = @lines.reject { |line| line.start_with?(other) }
    kept.join.gsub(/^[ +-]/, "")
  end
end
