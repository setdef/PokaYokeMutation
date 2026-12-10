# frozen_string_literal: true

# The run starts every process in the bundle of this project's Gemfile, so
# Bundler has resolved the gems when this helper loads.
require "bundler"
Bundler.require

require "greeter"
require "minitest/autorun"
