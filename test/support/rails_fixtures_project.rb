# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require_relative("rails_project")
require_relative("sqlite_shop")

# A small Rails 8.1 app, written from strings as the files that `rails new`
# makes for it, with Minitest tests for a model that use a fixture, a SQLite
# database in a file for each run, and the test helper of the caller. The
# tests run it in processes of their own, with the gems it needs at the
# versions that the bundle locks, and with no network and no database server.
module RailsFixturesProject
  include RailsProject
  include SQLiteShop

  # The gems of the app's processes: `pym`'s own, and the ones
  # that the app's boot file, test helper, and database load.
  FIXTURE_GEMS = [*LockedGems.needed, "railties", "bootsnap", "tzinfo-data", *SQLiteShop::GEMS].freeze
  FIXTURE_ENVIRONMENT = LockedGems.environment(FIXTURE_GEMS).freeze
  # The fixture of the model's table, which `fixtures :all` loads before each
  # test, and the tests that count on it: the first checks that it is the only
  # row, which holds only while the fixtures go into the database of the run,
  # and the third checks which database that is.
  PRODUCTS = <<~YAML
    pen:
      name: Pen
      price: 200
      quantity: 150
  YAML
  PRODUCT_TESTS = <<~'RUBY'
    require "test_helper"

    class ProductTest < ActiveSupport::TestCase
      test "takes ten off the price" do
        assert_equal(1, Product.count)
        assert_equal(190, products(:pen).discounted_price)
      end

      test "is bulk from a hundred" do
        assert_predicate(products(:pen), :bulk?)
        refute_predicate(Product.new(quantity: 50), :bulk?)
      end

      test "uses the database of its run" do
        assert_match(%r{\Astorage/test-\d+\.sqlite3\z}, ActiveRecord::Base.connection_db_config.database)
      end
    end
  RUBY
  private_constant(:FIXTURE_GEMS, :PRODUCTS, :PRODUCT_TESTS)
  public_constant(:FIXTURE_ENVIRONMENT)

  def fixtures_rails_app(helper, forkless: false)
    sqlite_shop_files(forkless:).merge(
      "test/test_helper.rb": helper,
      "test/fixtures/products.yml": PRODUCTS,
      "test/models/product_test.rb": PRODUCT_TESTS
    )
  end

  # Runs `pym verify` with the +flags+ on the app, with +helper+ as its test
  # helper.
  def fixtures_rails_run(helper, *flags, forkless: false)
    app = fixtures_rails_app(helper, forkless:)
    sqlite_rails_run(*flags, forkless:, app:, env: FIXTURE_ENVIRONMENT, gems: FIXTURE_GEMS)
  end
end
