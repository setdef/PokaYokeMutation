# frozen_string_literal: true

# As `bundle gem` writes a gemspec, this one requires the version file, so
# Bundler loads that file while it sets up the bundle.
require_relative "lib/invoice/version"

Gem::Specification.new do |spec|
  spec.name = "invoice"
  spec.version = Invoice::VERSION
  spec.authors = ["Invoice's authors"]
  spec.summary = "Says whether an invoice gets a discount."
  spec.files = ["lib/invoice.rb", "lib/invoice/version.rb"]
  spec.required_ruby_version = ">= 3.3"
  spec.metadata["rubygems_mfa_required"] = "true"
end
