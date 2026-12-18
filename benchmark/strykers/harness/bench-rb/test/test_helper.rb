# frozen_string_literal: true

# Off when COVERAGE is "off", as a mutation testing run of the other ports runs their tests without measuring coverage.
unless ENV["COVERAGE"] == "off"
  require "simplecov"
  SimpleCov.start do
    enable_coverage :branch
    skip "/test/"
    skip "/vendor/"
    cover "lib/**/*.rb"
    minimum_coverage line: 100, branch: 100
  end
end

require "minitest/autorun"
require "stringio"
require_relative "support"
