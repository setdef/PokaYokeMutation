# frozen_string_literal: true

require_relative("private_constant_docs")
require_relative("ruby_doc_comments")
require "rbs/cli"

namespace :docs do
  desc "Fail when a comment in lib sits above a definition, where RDoc would take it as documentation"
  task :placement do
    faults = Dir.glob("lib/**/*.rb").flat_map { |path| RubyDocComments.in_source(File.read(path), path) }
    next puts("No comment in lib sits above a definition.") if faults.empty?

    abort(faults.join("\n"))
  end

  desc "Fail when a signature sits on the wrong side of sig/_internal/ for its constant's visibility, " \
    "when a private_constant call has a receiver whose const_added hook makes its constants private already, " \
    "or when the signatures outside sig/_internal/ don't validate on their own"
  task :private_constants do
    read = -> (pattern) { Dir.glob(pattern).map { |path| [path, File.read(path)] } }
    faults = PrivateConstantDocs.in_sources(read.call("lib/**/*.rb"), read.call("sig/**/*.rbs"))
    abort(faults.join("\n")) unless faults.empty?

    # A user's RBS environment loads the gem's signatures without sig/_internal/.
    public_signatures = Dir.glob("sig/**/*.rbs").grep_v(%r{\Asig/_internal/}).flat_map { |path| ["-I", path] }
    validated = RBS::CLI.new(stdout: $stdout, stderr: $stderr).run([*public_signatures, "validate"])
    abort("The signatures outside sig/_internal/ don't validate on their own.") if validated.nonzero?

    puts(
      "Every signature sits where its constant's visibility puts it, no private_constant call repeats a hook, " \
        "and the public signatures validate on their own."
    )
  end
end
