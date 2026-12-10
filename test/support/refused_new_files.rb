# frozen_string_literal: true

require_relative("../test_helper")
require "minitest/mock"

# Stands for a system that refuses to make the new file that a whole file
# replacement writes first, as a folder that the account can't write in does,
# and leaves every other file alone.
module RefusedNewFiles
  def refusing_new_files(&)
    real = File.method(:open)
    refuse = lambda do |name, *rest, **options, &block|
      raise(Errno::EACCES, name) if name.end_with?(".tmp")

      real.call(name, *rest, **options, &block)
    end
    File.stub(:open, refuse, &)
  end
end
