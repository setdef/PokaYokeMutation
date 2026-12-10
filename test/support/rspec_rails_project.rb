# frozen_string_literal: true

require_relative("../test_helper")
require_relative("doc_snippets")
require_relative("locked_gems")
require_relative("rails_project")
require_relative("rspec_rails_install")
require_relative("rspec_rails_shop")
require_relative("sqlite_shop")

# A small Rails 8.1 app, written from strings as the files that `rails new`
# and `rails generate rspec:install` make for it, with rspec-rails specs for a
# model and for a request, a SQLite database in a file for each run, and the
# transactional fixtures that rspec:install turns on. The tests run it in
# processes of their own, with the gems it needs at the versions that the
# bundle locks, and with no network and no database server.
module RSpecRailsProject
  include RailsProject
  include SQLiteShop
  include RSpecRailsInstall
  include RSpecRailsShop

  # The gems of the app's processes: `pym`'s own, and the ones
  # that the app's boot file, specs, and database load.
  SPEC_GEMS = [*LockedGems.needed, "railties", "bootsnap", "tzinfo-data", *SQLiteShop::GEMS, "rspec-rails"].freeze
  SPEC_ENVIRONMENT = LockedGems.environment(SPEC_GEMS).freeze
  public_constant(:SPEC_ENVIRONMENT)

  private_constant(:SPEC_GEMS)

  def rspec_rails_app(forkless: false)
    installed = rspec_install_files
    helper = [installed[:"spec/rails_helper.rb"], run_database].join("\n")
    sqlite_shop_files(forkless:).merge(shop_files, installed, "spec/rails_helper.rb": helper)
  end

  # What the how-to for a Rails app adds to the spec helper, so that each
  # process has a database of its own.
  def run_database
    DocSnippets.of("how-to/verify-a-rails-app.md").ruby("With rspec-rails")
  end

  def rspec_rails_run(*flags, forkless: false)
    sqlite_rails_run(*flags, forkless:, app: rspec_rails_app(forkless:), env: SPEC_ENVIRONMENT, gems: SPEC_GEMS)
  end
end
