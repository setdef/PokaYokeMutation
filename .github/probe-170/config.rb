# frozen_string_literal: true

# Writes the configuration file for verifying this repository, from the repository's root and inside its
# bundle: the scope is lib/ without the files that a project process has loaded by the time it installs its
# hook, in any of its three modes (found from $LOADED_FEATURES after loading the mode's code and building the
# Minitest runner), and the test files are test/ without test/fixtures/ and test/pym/project_process/.
#
#   ruby config.rb OUT.kdl          writes the file and prints how many files each mode loaded
#   ruby config.rb child MODE       prints the files of lib/ that one mode has loaded
require "open3"
require "rbconfig"

root = Dir.pwd

if ARGV.first == "child"
  $LOAD_PATH.unshift(File.join(root, "lib"))
  require "pym/namespace"
  require "pym/project_process"
  module PokaYokeMutation
    ProjectProcess::MODES.fetch(ARGV.fetch(1)).call
    ProjectProcess::TestRunners::BY_NAME.fetch("minitest").new(Dir.pwd)
  end
  lib = File.join(root, "lib") + "/"
  puts($LOADED_FEATURES.select { it.start_with?(lib) }.map { it.delete_prefix("#{root}/") }.sort)
  exit
end

modes = %w[ahead fork-parent fresh]
loaded = modes.to_h do |mode|
  out, status = Open3.capture2(RbConfig.ruby, __FILE__, "child", mode)
  abort("mode #{mode} failed") unless status.success?
  [mode, out.lines.map(&:chomp)]
end
loaded.each { |mode, files| warn("#{mode}: #{files.size} files") }
left_out = loaded.values.flatten.uniq.sort
warn("left out of scope: #{left_out.size} files")

scope = ["lib/**/*.rb", *left_out.map { "!#{it}" }]
File.write(ARGV.fetch(0), <<~KDL)
  test-runner minitest
  scope #{scope.map(&:inspect).join(" ")}
  concurrency 4
  ignore-static #true
  minitest {
      test-files "test/**/*_test.rb" "!test/fixtures/**/*" "!test/pym/project_process/**/*"
  }
KDL
