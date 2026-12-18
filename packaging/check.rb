# frozen_string_literal: true

# Checks the platform gem that gem.rb packed: installed with the Ruby that
# runs this script, its executable prints the version and runs the sample
# project, whose processes have to run on that Ruby, which the gem's
# launcher hands the app as the project's Ruby. The sample project's
# configuration is a KDL file, so the run loads ferro-kdl, and the command
# line loads ferro-usage_lib. Its scope includes an ERB template, so the run
# loads Herb, which the app has on every platform but Windows, where pym
# has to refuse the template instead. Run it in the repository's
# folder, outside any bundle, on the Ruby to run the project's tests with, as
# `ruby packaging/check.rb`.
require "English"
require "fileutils"
require "json"
require "rbconfig"
require "tmpdir"

root = File.expand_path("..", __dir__)
packed = Dir[File.join(root, "tmp", "app", "gem", "pym-*.gem")].first || abort("gem.rb has packed no gem")
version = File.read(File.join(root, "lib", "pym", "version.rb"))[/VERSION = "(.+)"/, 1]
home = Dir.mktmpdir("pym-gem-home")
at_exit { FileUtils.remove_entry(home, true) }
install = ["install", "--local", "--no-document", "--install-dir", home, packed]
system(RbConfig.ruby, "-S", "gem", *install, exception: true)
# RubyGems' script for the executable, as a user's shell runs it, with the
# installed gem where RubyGems looks first.
program = [RbConfig.ruby, File.join(home, "bin", "pym")]
# The run unsets the variables that name the project's Ruby in every
# process that it starts, so the project's test reads this one.
environment = { GEM_HOME: home, CHECKED_RUBY: RbConfig.ruby }.transform_keys(&:to_s)

printed = IO.popen(environment, [*program, "--version"], &:read)
unless $CHILD_STATUS.success? && printed.chomp == version
  abort("pym --version printed #{printed.inspect}, not #{version}")
end

# The steps of the check on its copy of the sample project.
module SampleCopy
  # A poka-yoke of the template, which rejects its red rabbit only when Herb
  # found the template's tags and the project's ERB rendered its
  # instrumented template.
  RECEIPT_TEST = <<~RUBY
    require "erb"
    require "test_helper"

    class ReceiptTest < Minitest::Test
      def test_renders_the_total
        text = File.read(File.expand_path("../lib/receipt.text.erb", __dir__))
        assert_equal("Total: 5\\n", ERB.new(text).result_with_hash(total: 3, tax: 2))
      end
    end
  RUBY
  # A poka-yoke that passes only on the Ruby that runs the check.
  RUBY_TEST = <<~RUBY
    require "rbconfig"
    require "test_helper"

    class RubyTest < Minitest::Test
      def test_runs_on_the_ruby_that_runs_the_check
        assert_equal(ENV.fetch("CHECKED_RUBY"), RbConfig.ruby)
      end
    end
  RUBY
  REFUSAL = "can't make red rabbits from ERB templates on Windows"
  private_constant(:RECEIPT_TEST, :RUBY_TEST, :REFUSAL)

  # Copies the sample project into +project+, with the files that make the
  # run load each part of the app.
  def self.lay_down(root, project)
    FileUtils.cp_r(File.join(root, "test", "fixtures", "sample_project", "."), project)
    write_configuration(project)
    File.write(File.join(project, "lib", "receipt.text.erb"), "Total: <%= total + tax %>\n")
    File.write(File.join(project, "test", "receipt_test.rb"), RECEIPT_TEST)
    File.write(File.join(project, "test", "ruby_test.rb"), RUBY_TEST)
    write_table(project)
  end

  # A KDL file, which the app reads with ferro-kdl.
  def self.write_configuration(project)
    FileUtils.mkdir_p(File.join(project, ".config", "pym"))
    File.write(File.join(project, ".config", "pym", "config.kdl"), <<~KDL)
      scope "lib/**/*.rb" "lib/**/*.erb"
      test-runner "minitest"
      reporters "json"
    KDL
  end

  # Enough to parse that the instrumenter parses the file's plain mutants in
  # a pool of parse workers, which run on the app's Ruby.
  def self.write_table(project)
    methods = (1..600).map { |number| "  def self.at#{number}(a, b) = ((a + #{number}) * b) - (a / 2) > #{number}\n" }
    File.write(File.join(project, "lib", "table.rb"), "module Table\n#{methods.join}end\n")
  end

  # On Windows, where the app doesn't have Herb, pym has to refuse the
  # template in scope, and the flags of the run after it leave the template
  # out.
  def self.flags_after_refusal(environment, program, project)
    return [] unless Gem.win_platform?

    refused = IO.popen(environment, [*program, "verify", { err: %i[child out] }], chdir: project, &:read)
    stopped = $CHILD_STATUS.exitstatus == 2 && refused.include?(REFUSAL)
    abort("pym didn't refuse the template on Windows: #{refused}") unless stopped
    ["--scope", "lib/**/*.rb"]
  end

  # The statuses of the run's red rabbits, by file, from its JSON log.
  def self.statuses(project)
    report = JSON.parse(File.read(File.join(project, "reports", "mutation", "mutation.json")))
    report["files"].transform_values { |file| file["mutants"].map { |red_rabbit| red_rabbit["status"] } }
  end
end

Dir.mktmpdir("pym-app") do |project|
  SampleCopy.lay_down(root, project)
  flags = SampleCopy.flags_after_refusal(environment, program, project)
  system(environment, *program, "verify", *flags, chdir: project, exception: true)
  files = SampleCopy.statuses(project)
  every = files.values.flatten
  abort("the run killed no mutant: #{every.tally}") unless every.include?("Killed")
  template = files.fetch("lib/receipt.text.erb", [])
  killed = Gem.win_platform? || template.include?("Killed")
  abort("the run killed no mutant of the template: #{template.tally}") unless killed
  puts(every.tally)
end
