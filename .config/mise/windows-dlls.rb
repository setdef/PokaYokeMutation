# frozen_string_literal: true

# Copies the DLLs that the extensions of Nokogiri and sqlite3 import, from the
# MSYS2 packages that mise.toml pins, into the bin folder of the Ruby that
# runs this script, beside the DLLs that Outfit's build carries. mise runs it
# on x64 Windows once it has installed those packages, with them and that Ruby
# on the PATH. An extension that Bundler compiles against the packages loads
# once the DLLs are there, where Fledge puts the DLLs that an app's extensions
# import.
require "fileutils"
require "rbconfig"

dlls = %w[libxml2-16.dll libxslt-1.dll libexslt-0.dll zlib1.dll liblzma-5.dll libiconv-2.dll libsqlite3-0.dll]
folders = ENV.fetch("PATH").split(File::PATH_SEPARATOR)
target = RbConfig::CONFIG["bindir"]
dlls.each do |dll|
  source = folders
    .map { |folder| File.join(folder, dll) }
    .find { |path| File.file?(path) }
  abort("windows-dlls.rb: no folder on the PATH holds #{dll}") unless source
  FileUtils.cp(source, target)
end
