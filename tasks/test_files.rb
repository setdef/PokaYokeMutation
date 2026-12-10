# frozen_string_literal: true

# Requires each of the suite's test files, in a random order, as Minitest's
# test task does, so that the command that runs the suite names this one
# file. A command line on Windows holds at most 32,767 characters, and the
# test task names each file there, in a `require` of its own.
#
# test/fixtures holds sample projects, whose own tests run only inside the
# processes that a test of Poka-Yoke Mutation starts in them.
#
# The suite always measures coverage. test/test_helper.rb skips SimpleCov when
# COVERAGE is "off", which the Rake task of gate:impact sets for the run of
# one test file, so a run of the whole suite from a shell that still has that
# setting would pass without the coverage minimums.
if ENV["COVERAGE"] == "off"
  abort("The whole suite always measures coverage, so don't run it with COVERAGE=off. Unset COVERAGE.")
end

(Dir.glob("test/**/*.rb") - Dir.glob("test/fixtures/**/*")).shuffle.each { |file| require(file) }
