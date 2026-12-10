# frozen_string_literal: true

require "fileutils"
require_relative("usage_files")

namespace :docs do
  desc "Write the man page and the shell completion scripts of the pym command from pym.usage.kdl"
  task :usage_files do
    UsageFile::ALL.each do |file|
      FileUtils.mkdir_p(File.dirname(file.path))
      File.binwrite(file.path, file.text)
    end
  end
end
