# frozen_string_literal: true

# Steep loads the signatures of both targets into each, so each target needs
# the libraries that every signature names. With fewer, Steep finds no type
# error in the target's files and says nothing of it.
libraries = %w[
  json
  etc
  open3
  pathname
  fileutils
  minitest
  date
  time
  digest
  timeout
  tempfile
  tmpdir
  uri
  stringio
  securerandom
  erb
  prism
  psych
  did_you_mean
  net-http
  openssl
  socket
  ipaddr
  ripper
  rbs
  delegate
  ferro-kdl
  ferro-usage_lib
]

target :lib do
  # steep/ holds signatures for the parts of gems that ship none, which the
  # gem doesn't publish.
  signature "sig", "steep"
  check "lib"

  # Steep's default level reports no MethodDefinitionMissing, and all_error
  # makes it an error, so each Data class names its members in a
  # `# @dynamic` annotation in its body: an annotation, not an ignore.
  configure_code_diagnostics(Steep::Diagnostic::Ruby.all_error)

  libraries.each { |name| library(name) }
end

target :tasks do
  signature "tasks/sig"
  check "tasks"

  configure_code_diagnostics(Steep::Diagnostic::Ruby.all_error)

  libraries.each { |name| library(name) }
end
