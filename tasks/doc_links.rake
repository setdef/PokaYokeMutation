# frozen_string_literal: true

require_relative("doc_links")

namespace :docs do
  desc "Fail when a relative link in Markdown points to a file, or to a heading, that isn't there"
  task :links do
    # Tracked files and those that git doesn't track and doesn't ignore, since
    # a link in a page that isn't committed yet counts too.
    listed = IO.popen(%w[git ls-files -z --cached --others --exclude-standard], &:read).split("\0")
    files = listed.select { |path| File.extname(path) == ".md" && File.file?(path) }
    faults = DocLinks.faults(files.to_h { |path| [path, File.read(path)] }, -> (path) { File.exist?(path) })
    next puts("Every relative link in Markdown points to a file and a heading that are there.") if faults.empty?

    abort(faults.join("\n"))
  end
end
