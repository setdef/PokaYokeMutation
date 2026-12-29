# frozen_string_literal: true

# The app's program, which the command of the gem that Fledge writes starts.
$LOAD_PATH.unshift(File.join(__dir__, "lib"))
require "pym"

# Fledge's launcher sets the app's bundle up, and leaves RUBYOPT and
# BUNDLE_GEMFILE naming it, so every Ruby that the run started would set up
# the app's bundle too, which the project's Ruby can't: it stopped with
# Bundler::GemNotFound for the app's Prism. Bundler.original_env is the
# environment that the launcher started from, the user's own BUNDLE_
# variables among it, so the run starts every process as it would outside
# the app.
exit(Bundler.with_original_env { PokaYokeMutation.main(ARGV) })
