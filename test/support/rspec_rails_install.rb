# frozen_string_literal: true

require_relative("../test_helper")

# The files that `rails generate rspec:install` makes in a Rails app, as
# rspec-rails 8.1.0 makes them, without the comments that explain each setting.
module RSpecRailsInstall
  OPTIONS = "--require spec_helper\n"
  SPEC_HELPER = <<~RUBY
    RSpec.configure do |config|
      config.expect_with :rspec do |expectations|
        expectations.include_chain_clauses_in_custom_matcher_descriptions = true
      end

      config.mock_with :rspec do |mocks|
        mocks.verify_partial_doubles = true
      end

      config.shared_context_metadata_behavior = :apply_to_host_groups
    end
  RUBY
  RAILS_HELPER = <<~RUBY
    require "spec_helper"
    ENV["RAILS_ENV"] ||= "test"
    require_relative "../config/environment"
    abort("The Rails environment is running in production mode!") if Rails.env.production?
    require "rspec/rails"

    begin
      ActiveRecord::Migration.maintain_test_schema!
    rescue ActiveRecord::PendingMigrationError => e
      abort e.to_s.strip
    end

    RSpec.configure do |config|
      config.fixture_paths = [
        Rails.root.join("spec/fixtures")
      ]

      config.use_transactional_fixtures = true

      config.filter_rails_from_backtrace!
    end
  RUBY
  private_constant(:OPTIONS, :RAILS_HELPER, :SPEC_HELPER)

  def rspec_install_files
    { ".rspec": OPTIONS, "spec/spec_helper.rb": SPEC_HELPER, "spec/rails_helper.rb": RAILS_HELPER }
  end
end
