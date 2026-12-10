# frozen_string_literal: true

# Copies the DLLs that the extensions of Nokogiri and sqlite3 import, from the
# MSYS2 packages that mise.toml pins, into the ruby_builtin_dlls folder of the
# Ruby that runs this script. mise runs it on x64 Windows once it has
# installed those packages, with them and Fledge's Ruby on the PATH. That Ruby
# looks for a DLL only in System32 and in its own folders, so an extension
# that Bundler compiles against the packages loads only once the DLLs are
# there.
require "fileutils"
require "rbconfig"

dlls = %w[libxml2-16.dll libxslt-1.dll libexslt-0.dll zlib1.dll liblzma-5.dll libiconv-2.dll libsqlite3-0.dll]
folders = ENV.fetch("PATH").split(File::PATH_SEPARATOR)
target = File.join(RbConfig::CONFIG["bindir"], "ruby_builtin_dlls")
dlls.each do |dll|
  source = folders
    .map { |folder| File.join(folder, dll) }
    .find { |path| File.file?(path) }
  abort("windows-dlls.rb: no folder on the PATH holds #{dll}") unless source
  FileUtils.cp(source, target)
end
