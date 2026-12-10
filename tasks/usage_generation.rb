# frozen_string_literal: true

require "open3"

# What the usage command writes from pym.usage.kdl, the Usage spec of the
# command line, as the pages, the man page, and the completion scripts that
# `rake docs:usage_pages` and `rake docs:usage_files` write and that their
# tests compare.
#
#   UsageGeneration.call("docs/page.md", ["markdown", "--out-file", "-"]) # => "<!-- ... -->"
module UsageGeneration
  SPEC = "pym.usage.kdl"
  ROOT = File.expand_path("..", File.dirname(__FILE__))

  # The usage command's failure to write something.
  class Unwritten < StandardError
  end
  public_constant(:SPEC, :Unwritten)
  private_constant(:ROOT)

  # What `usage generate ARGUMENTS --file SPEC` writes to standard output, run in the
  # repository's folder so that a header that names the spec names it as
  # SPEC, with no path of the computer in it. NAME is what the output is for,
  # which the error names.
  # Raises Unwritten when the usage command fails.
  def self.call(name, arguments)
    command = ["usage", "generate", *arguments, "--file", SPEC]
    out, err, status = Open3.capture3(*command, chdir: ROOT)
    raise(Unwritten, "usage couldn't write #{name} from #{SPEC}: #{err}") unless status.success?

    out
  end
end
