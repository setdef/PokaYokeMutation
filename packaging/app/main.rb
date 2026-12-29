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
#
# The PATH alone comes from ENV. Inside another bundle, as under `bundle
# exec`, Bundler.original_env has the PATH from before that bundle, and not the
# one that the command was started with. ENV has that one, behind the folder of
# the app's Ruby, which SearchPath leaves out, and, before that folder, the bin
# folder of the app's bundle, which Bundler's setup puts there and this drops.
path = ENV.fetch("PATH")
# As bytes, because an environment variable can hold any bytes.
own = "#{Bundler.bundle_path}/bin#{File::PATH_SEPARATOR}".b
started_with = String.new(path.b.delete_prefix(own), encoding: path.encoding)
exit(
  Bundler.with_original_env do
    environment = ENV.to_h.merge({ PATH: started_with }.transform_keys(&:to_s))
    PokaYokeMutation.main(ARGV, env: environment)
  end
)
