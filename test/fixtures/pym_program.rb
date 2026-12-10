# frozen_string_literal: true

# `pym` as its Fledge app runs it (packaging/app/main.rb), for the tests that
# start it in a process of their own. The app's program also leaves the
# bundle that the app's launcher sets up, which a process that the suite
# starts doesn't have.
require "pym"

exit(PokaYokeMutation.main(ARGV))
