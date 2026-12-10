# frozen_string_literal: true

require "rdoc/task"

RDoc::Task.new do |rdoc|
  rdoc.rdoc_dir = ENV.fetch("RDOC_OUTPUT", "tmp/rdoc")
  # The documentation covers the public signatures alone. RDoc still reads
  # every signature under sig/ for the types of the methods it documents.
  rdoc.rdoc_files.include("sig/**/*.rbs")
  rdoc.rdoc_files.exclude("sig/_internal/**/*.rbs")
end

# Import shared quality tasks (owned by ruby_quality) plus per-repo tasks.
Dir.glob("tasks/**/*.rake").each { |r| import(r) }

# Default runs gates only, never fixers.
desc "Run every gate"
task default: %w[
  bundle:frozen
  test:ruby
  rubocop
  rubycritic
  steep
  architecture
  reuse:lint
  rdoc:coverage
  docs:placement
  docs:links
  docs:private_constants
]
