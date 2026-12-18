# make_x2.rb ROOT: writes the doubled program of each port: a second copy of the program and of its tests, under another name, beside the first.
require "fileutils"
require "json"
require "pathname"

root = Pathname(ARGV.fetch(0))

# What a port holds only after a build, a test run, or a mutation run.
BUILD_OUTPUT = %w[node_modules target bin obj reports StrykerOutput coverage .stryker-tmp .bsp vendor .mise .nuget .dotnet-home .tmp].freeze

def copy_tree(from, to)
  to.mkpath
  from.children.each do |child|
    next if BUILD_OUTPUT.include?(child.basename.to_s)

    child.directory? ? copy_tree(child, to / child.basename) : FileUtils.cp(child, to / child.basename, preserve: true)
  end
end

def fresh(root, name)
  target = root / "#{name}-x2"
  FileUtils.rm_rf(target)
  copy_tree(root / name, target)
  # Scala's sbt keeps its own build of the build in project/project.
  FileUtils.rm_rf(target / "project" / "project")
  target
end

def rewrite(path)
  path.write(yield(path.read))
end

def replace_all(text, from, to)
  text.gsub(from) { to }
end

# TypeScript: src2/ and test2/, a copy of src/ and test/.
ts = fresh(root, "bench-ts")
copy_tree(ts / "src", ts / "src2")
copy_tree(ts / "test", ts / "test2")
(ts / "test2").glob("*.ts").each { |f| rewrite(f) { |t| replace_all(t, '"../src/', '"../src2/') } }
rewrite(ts / "vitest.config.ts") do |t|
  t = replace_all(t, 'include: ["test/**/*.test.ts"]', 'include: ["test/**/*.test.ts", "test2/**/*.test.ts"]')
  t = replace_all(t, 'include: ["src/**/*.ts"]', 'include: ["src/**/*.ts", "src2/**/*.ts"]')
  replace_all(t, 'exclude: ["src/types.ts"]', 'exclude: ["src/types.ts", "src2/types.ts"]')
end
rewrite(ts / "tsconfig.json") { |t| replace_all(t, '"include": ["src", "test", "vitest.config.ts"]', '"include": ["src", "test", "src2", "test2", "vitest.config.ts"]') }
config = JSON.parse((ts / "stryker.config.json").read)
config["mutate"] = ["src/**/*.ts", "src2/**/*.ts", "!src/types.ts", "!src2/types.ts"]
(ts / "stryker.config.json").write("#{JSON.pretty_generate(config)}\n")

# Ruby: module Logsum2 in lib2/, whose types and errors are Logsum's, so that both copies' tests share test/support.rb.
rb = fresh(root, "bench-rb")
copy_tree(rb / "lib", rb / "lib2")
(rb / "lib2").glob("*.rb").each { |f| rewrite(f) { |t| t.gsub(/\bLogsum\b/) { "Logsum2" } } }
types = %w[Timestamp LogEntry LineError Filters Options Count Rate Timing Session Latency Summary Table]
(rb / "lib2" / "types.rb").write(<<~RUBY + types.map { |n| "  #{n} = Logsum::#{n}\n" }.join + "end\n")
  # frozen_string_literal: true

  require_relative "../lib/types"

  module Logsum2
RUBY
(rb / "lib2" / "errors.rb").write(<<~RUBY)
  # frozen_string_literal: true

  require_relative "../lib/errors"

  module Logsum2
    LogParseError = Logsum::LogParseError
    UsageError = Logsum::UsageError
  end
RUBY
(rb / "test2").mkpath
FileUtils.cp(rb / "test" / "support.rb", rb / "test2" / "support.rb")
renames = { /\bFake\b/ => "Fake2", /\bLOG\b/ => "LOG2", /\bTABLE\b/ => "TABLE2", /\bEMPTY\b/ => "EMPTY2", /\bCOUNTS\b/ => "COUNTS2",
            /(?<![\w.:])fake\(/ => "fake2(", /(?<![\w.:])filters\(/ => "filters2(", /(?<![\w.:])session\(/ => "session2(",
            /\bassert_match_object\b/ => "assert_match_object2" }
(rb / "test").glob("*_test.rb").each do |f|
  text = f.read.gsub(/\bLogsum\b/) { "Logsum2" }
  renames.each { |pattern, name| text = text.gsub(pattern) { name } }
  text = text.gsub(/^describe "/) { 'describe "copy2 ' }
  text = replace_all(text, '"../lib/main.rb"', '"../lib2/main.rb"')
  text = text.sub(%(require "test_helper"\n)) { %(require "test_helper"\nrequire_relative "../lib2/cli"\n) }
  (rb / "test2" / f.basename).write(text)
end
rewrite(rb / "Rakefile") { |t| replace_all(t, 'task.pattern = "test/**/*_test.rb"', 'task.test_files = FileList["test/**/*_test.rb", "test2/**/*_test.rb"]') }
rewrite(rb / "test" / "test_helper.rb") { |t| replace_all(t, 'cover "lib/**/*.rb"', %(cover "lib/**/*.rb"\n    cover "lib2/**/*.rb")) }
rewrite(rb / ".config" / "pym" / "config.kdl") do |t|
  t = replace_all(t, 'scope "lib/**/*.rb" "!lib/types.rb"', 'scope "lib/**/*.rb" "lib2/**/*.rb" "!lib/types.rb" "!lib2/types.rb"')
  replace_all(t, 'test-files "test/**/*_test.rb"', 'test-files "test/**/*_test.rb" "test2/**/*_test.rb"')
end

# C#: namespace Logsum2 in src/Logsum/Copy2/, with its tests in test/Logsum.Tests/Copy2/.
cs = fresh(root, "bench-cs")
[[cs / "src" / "Logsum", cs / "src" / "Logsum" / "Copy2"], [cs / "test" / "Logsum.Tests", cs / "test" / "Logsum.Tests" / "Copy2"]].each do |source, target|
  target.mkpath
  source.glob("*.cs").each do |f|
    next if f.basename.to_s == "AssemblyInfo.cs"

    # Stryker.NET compiles the mutated project itself, with no StartupObject, so the copy's entry point gets another
    # name: a project holds one method named Main.
    text = f.read.gsub(/\bLogsum\b/) { "Logsum2" }
    (target / f.basename).write(replace_all(replace_all(text, "static int Main(", "static int Start("), "Program.Main(", "Program.Start("))
  end
end

# Scala: package logsum2, beside package logsum.
sc = fresh(root, "bench-scala")
%w[main test].each do |kind|
  source = sc / "src" / kind / "scala" / "logsum"
  target = sc / "src" / kind / "scala" / "logsum2"
  target.mkpath
  source.glob("*.scala").each do |f|
    (target / f.basename).write(replace_all(replace_all(f.read, "package logsum\n", "package logsum2\n"), "scala/logsum/", "scala/logsum2/"))
  end
end
puts "done"
