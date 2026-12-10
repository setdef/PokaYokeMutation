# frozen_string_literal: true

require_relative("doc_links")
require_relative("markdown_readers")

namespace :docs do
  desc "Fail when a relative link in Markdown points to a file, or to a heading, that isn't there"
  task :links do
    git = -> (command) { IO.popen(command, &:read) }
    files = MarkdownReaders.files(git).select { |path| File.file?(path) }
    faults = DocLinks.faults(files.to_h { |path| [path, File.read(path)] }, -> (path) { File.exist?(path) })
    next puts("Every relative link in Markdown points to a file and a heading that are there.") if faults.empty?

    abort(faults.join("\n"))
  end
end
