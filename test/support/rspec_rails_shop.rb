# frozen_string_literal: true

require_relative("../test_helper")

# A shop's products, as a Rails app with rspec-rails specs has them: a model, a
# controller, and a database table, with a model spec and a request spec. Each
# spec runs the code that the red rabbits of one file change, rejects most of
# them, and falsely accepts the rest: the model spec falsely accepts the red
# rabbit that reads `>` for `>=`, and the request spec the red rabbit that
# makes the condition `true` and the one that reads `>` for `>=`, because every
# quantity that the specs give is over 100.
# Each spec makes a row and checks that it is the only one, which holds only
# while the transaction of each example rolls back the rows of the ones
# before it.
module RSpecRailsShop
  MODEL_SPEC = "./spec/models/product_spec.rb[1:1]"
  REQUEST_SPEC = "./spec/requests/products_spec.rb[1:1]"
  public_constant(:MODEL_SPEC, :REQUEST_SPEC)

  ROUTES = <<~RUBY
    Rails.application.routes.draw do
      resources :products, only: :show
    end
  RUBY
  # The request spec rejects the red rabbit that changes line 4, and of those
  # that change line 8, it rejects some and can't reject the others.
  CONTROLLER = <<~RUBY
    class ProductsController < ActionController::API
      def show
        product = Product.find(params[:id])
        render(json: { name: product.name, stock: stock(product) })
      end

      private def stock(product)
        (product.quantity >= 100) ? "plenty" : "low"
      end
    end
  RUBY
  MODEL_SPEC_SOURCE = <<~RUBY
    require "rails_helper"

    RSpec.describe Product, type: :model do
      it "takes ten off the price" do
        product = Product.create!(name: "Pen", price: 200, quantity: 150)

        expect(Product.count).to eq(1)
        expect(product.discounted_price).to eq(190)
        expect(product).to be_bulk
        expect(Product.new(quantity: 50)).not_to be_bulk
      end
    end
  RUBY
  REQUEST_SPEC_SOURCE = <<~RUBY
    require "rails_helper"

    RSpec.describe "Products", type: :request do
      it "shows a product" do
        product = Product.create!(name: "Pen", price: 200, quantity: 150)

        get product_path(product)

        expect(Product.count).to eq(1)
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body).to eq("name" => "Pen", "stock" => "plenty")
      end
    end
  RUBY
  private_constant(:CONTROLLER, :MODEL_SPEC_SOURCE, :REQUEST_SPEC_SOURCE, :ROUTES)

  def shop_files
    {
      "config/routes.rb": ROUTES,
      "app/controllers/products_controller.rb": CONTROLLER,
      "spec/models/product_spec.rb": MODEL_SPEC_SOURCE,
      "spec/requests/products_spec.rb": REQUEST_SPEC_SOURCE,
    }
  end
end
