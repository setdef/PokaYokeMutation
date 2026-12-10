# frozen_string_literal: true

require "minitest/test_task"

# Clear the default test task created by Minitest::TestTask if it exists
Rake::Task["test"].clear if Rake::Task.task_defined?("test")

desc "Run all tests"
task test: "test:ruby"

namespace :test do
  # Create a specific Minitest task for Ruby core tests
  Minitest::TestTask.create(:core) do |t|
    # One file that requires the others, because the task puts a `require`
    # of each file it gets on the command line, and the suite's files came
    # within a few dozen characters of the longest command line Windows takes.
    t.test_globs = ["tasks/test_files.rb"]
  end

  desc "Run all Ruby tests"
  task ruby: ["test:core"]
end
