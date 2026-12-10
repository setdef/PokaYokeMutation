# frozen_string_literal: true

require_relative("../test_helper")

# A folder's path under the 8.3 short name that Windows gives it, such as
# C:/Users/RUNNER~1, where Windows keeps one. Everywhere else a folder has one
# name, so the path comes back as it is, and a test that starts from the short
# name still runs there.
module ShortFolderName
  KERNEL = "kernel32"
  SIZE = 32_768
  private_constant(:KERNEL, :SIZE)

  def self.of(folder)
    return folder unless Gem.win_platform?

    wide = "#{folder.tr('/', '\\')}\0".encode(Encoding::UTF_16LE)
    buffer = "\0".b * (SIZE * 2)
    length = function.call(wide, buffer, SIZE)
    return folder if length.zero? || length > SIZE

    buffer.byteslice(0, length * 2).force_encoding(Encoding::UTF_16LE).encode(Encoding::UTF_8).tr("\\", "/")
  end

  def self.function
    Fiddle::Function.new(
      Fiddle.dlopen(KERNEL)["GetShortPathNameW"],
      [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP, Fiddle::TYPE_INT],
      Fiddle::TYPE_INT
    )
  end
  private_class_method(:function)
end
