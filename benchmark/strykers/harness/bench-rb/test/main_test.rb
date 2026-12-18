# frozen_string_literal: true

require "test_helper"

describe "main" do
  def run_main(*argv)
    original = ARGV.dup
    ARGV.replace(argv)
    status = nil
    out, err = capture_io do
      load File.expand_path("../lib/main.rb", __dir__)
    rescue SystemExit => error
      status = error.status
    end
    [status, out, err]
  ensure
    ARGV.replace(original)
  end

  it "runs the program on the arguments and sets the exit code" do
    status, out, = run_main("--help")
    assert_includes out, "Usage: logsum"
    assert_equal 0, status
  end

  it "sets a failing exit code" do
    status, _, err = run_main
    assert_includes err, "no file given"
    assert_equal 2, status
  end
end
