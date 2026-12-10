# frozen_string_literal: true

require_relative("usage_generation")

# A file that the usage command writes from pym.usage.kdl, the Usage spec of
# the command line: the man page, and the script that completes `pym` in
# each shell that usage has one for. The gem ships them, so that a user can
# install them where the system looks for them.
#
#   UsageFile::MAN.text # => ".TH \"POKA-YOKE MUTATION\" 1\n..."
class UsageFile < Data.define(:path, :arguments)
  MAN = new("man/pym.1", %w[manpage])
  # Zsh finds a script by the name `_pym`, and the other shells take the
  # extension of their own.
  COMPLETIONS = [
    new("completions/pym.bash", %w[completion bash pym]),
    new("completions/_pym", %w[completion zsh pym]),
    new("completions/pym.fish", %w[completion fish pym]),
    new("completions/pym.nu", %w[completion nu pym]),
    new("completions/pym.ps1", %w[completion powershell pym]),
  ].freeze
  ALL = [MAN, *COMPLETIONS].freeze
  public_constant(:MAN, :COMPLETIONS, :ALL)

  # The file's text, as the usage command writes it from the spec now.
  # Raises UsageGeneration::Unwritten when the usage command fails.
  def text
    UsageGeneration.call(path, arguments)
  end

  # @dynamic path, arguments
end
