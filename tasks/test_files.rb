# frozen_string_literal: true

# Requires each of the suite's test files, in a random order, as Minitest's
# test task does, so that the command that runs the suite names this one
# file. A command line on Windows holds at most 32,767 characters, and the
# test task names each file there, in a `require` of its own.
#
# test/fixtures holds sample projects, whose own tests run only inside the
# processes that a test of Poka-Yoke Mutation starts in them.

(Dir.glob("test/**/*.rb") - Dir.glob("test/fixtures/**/*")).shuffle.each { |file| require(file) }
