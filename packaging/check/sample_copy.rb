# frozen_string_literal: true

require "English"
require "fileutils"
require "json"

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
  # Poka-yokes that pass only on the project's Ruby, and only when a process
  # that they start by name is of that Ruby too.
  RUBY_TEST = <<~RUBY
    require "rbconfig"
    require "test_helper"

    class RubyTest < Minitest::Test
      def test_runs_on_the_projects_ruby
        assert_equal(ENV.fetch("CHECKED_RUBY"), RbConfig.ruby)
      end

      def test_finds_the_projects_ruby_by_name
        assert_equal(ENV.fetch("CHECKED_RUBY"), IO.popen(["ruby", "-e", "print(RbConfig.ruby)"], &:read))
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

  # Checks that the verification that ended in +project+ really ran the
  # poka-yokes, the template's too, and prints how many red rabbits got each
  # status.
  def self.judge(project)
    files = statuses(project)
    every = files.values.flatten
    abort("the run killed no mutant: #{every.tally}") unless every.include?("Killed")
    template = files.fetch("lib/receipt.text.erb", [])
    killed = Gem.win_platform? || template.include?("Killed")
    abort("the run killed no mutant of the template: #{template.tally}") unless killed
    puts(every.tally)
  end

  # The statuses of the run's red rabbits, by file, from its JSON log.
  def self.statuses(project)
    report = JSON.parse(File.read(File.join(project, "reports", "mutation", "mutation.json")))
    report["files"].transform_values { |file| file["mutants"].map { |red_rabbit| red_rabbit["status"] } }
  end
end
