# frozen_string_literal: true

require_relative("../test_helper")
require_relative("rails_project")
require_relative("red_rabbit_judgments")

# The files that a Rails app with ActiveRecord on SQLite has, written from
# strings as `rails new` makes them for the environment of the tests: the
# application, the database's settings, a schema and its migration, and a
# model for a shop's products that has two methods, for the red rabbits. A
# poka-yoke of `discounted_price` rejects the red rabbit that changes line 3 of
# the model, and a poka-yoke of `bulk?` rejects those that change line 7,
# except the one that reads `>` for `>=`, which it can't reject: every quantity
# that the poka-yokes give is other than exactly 100.
module SQLiteShop
  include RedRabbitJudgments
  include RailsProject

  # The gems of the app's processes that ActiveRecord and its database load,
  # beside the ones of RailsProject.
  GEMS = %w[activerecord sqlite3].freeze
  APPLICATION = <<~RUBY
    require_relative "boot"
    require "action_controller/railtie"
    require "active_record/railtie"
    require "rails"

    module Shop
      class Application < Rails::Application
        config.load_defaults 8.1
        config.eager_load = false
        config.secret_key_base = "test"
      end
    end
  RUBY
  # The settings that `rails new` writes for SQLite, without the databases of
  # the environments that the tests don't use.
  DATABASE = <<~YAML
    default: &default
      adapter: sqlite3
      max_connections: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
      timeout: 5000

    test:
      <<: *default
      database: storage/test.sqlite3
  YAML
  MIGRATION = <<~RUBY
    class CreateProducts < ActiveRecord::Migration[8.1]
      def change
        create_table :products do |t|
          t.string :name, null: false
          t.integer :price, null: false
          t.integer :quantity, null: false
        end
      end
    end
  RUBY
  SCHEMA = <<~RUBY
    ActiveRecord::Schema[8.1].define(version: 2026_01_01_000000) do
      create_table "products", force: :cascade do |t|
        t.string "name", null: false
        t.integer "price", null: false
        t.integer "quantity", null: false
      end
    end
  RUBY
  PRODUCT = <<~RUBY
    class Product < ActiveRecord::Base
      def discounted_price
        price - 10
      end

      def bulk?
        quantity >= 100
      end
    end
  RUBY
  # What `rails db:test:prepare` does, which a project runs before its tests:
  # makes the database of the test environment from db/schema.rb. The tests'
  # `maintain_test_schema!` then finds it made.
  PREPARE = <<~RUBY
    ENV["RAILS_ENV"] = "test"
    require "./config/environment"
    Rails.application.load_tasks
    Rake::Task["db:test:prepare"].invoke
  RUBY
  private_constant(:APPLICATION, :DATABASE, :MIGRATION, :PREPARE, :PRODUCT, :SCHEMA)
  public_constant(:GEMS)

  def sqlite_shop_files(forkless: false)
    {
      "config/boot.rb": rails_boot(forkless),
      "config/application.rb": APPLICATION,
      "config/database.yml": DATABASE,
      "config/environment.rb": "require_relative \"application\"\nRails.application.initialize!\n",
      ".config/pym/config.kdl": CONFIG,
      "db/migrate/20260101000000_create_products.rb": MIGRATION,
      "db/schema.rb": SCHEMA,
      "app/models/product.rb": PRODUCT,
    }
  end

  # Runs `pym verify` with the +flags+ on +app+ after a copy of it has its
  # database prepared, with the +gems+ that the preparation loads.
  def sqlite_rails_run(*flags, app:, env:, gems:, forkless: false)
    rails_run(*flags, forkless:, app:, env:, prepared_by: PREPARE) do |root|
      run_program(PREPARE, {}, gems:, folder: root)
    end
  end
end
