# frozen_string_literal: true

require_relative("rails_project")

# The files that a Rails app adds to render a view through ActionView: the
# view, a test that renders it, and a configuration whose scope is the view
# alone. ActionView takes the encoding tag out of the view's text before its
# engine reads it, so the engine's text matches no template's, and only the
# handler's hook can serve the instrumented view. Each way of rendering the
# view that the tests check is a change to these files.
module RailsViewFiles
  VIEW = "app/views/prices/show.html.erb"
  RAILTIE = "require \"rails\"\nrequire \"action_controller/railtie\""
  SOURCE = "<%# encoding: utf-8 %><% if amount > 100 %>Large<% else %>Small<% end %>: <%= amount - 10 %>"
  CONFIG = %(scope "app/views/**/*.erb"\nreporters json\n)
  VIEWS = 'ActionView::Base.with_empty_template_cache.with_view_paths([Rails.root.join("app/views").to_s])'
  RENDER = 'views.render(template: "prices/show", locals: { amount: })'
  # What Rails' reloader does when a view's file changes: has ActionView
  # resolve each view again.
  CLEARING = "ActionView::LookupContext::DetailsKey.clear"
  TEST = <<~RUBY
    require "test_helper"

    class PriceViewTest < ActiveSupport::TestCase%<mixin>s
      test "shows the discounted amount" do
        assert_equal("Large: 190", render_price(200))
        assert_equal("Small: 40", render_price(50))
      end

      def render_price(amount)
        %<body>s
      end
    end
  RUBY
  # The test that writes over the view and renders it again.
  EDITING_TEST = <<~RUBY.freeze
    require "test_helper"

    class PriceViewTest < ActiveSupport::TestCase
      test "shows the changed view" do
        assert_equal("Small: 40", render_price(50))
        Rails.root.join("app/views/prices/show.html.erb").write("changed <%= amount %>")
        assert_equal("changed 50", render_price(50))
      end

      def render_price(amount)
        #{CLEARING}
        views = #{VIEWS}
        #{RENDER}
      end
    end
  RUBY
  # The controller, the route, and the test that render the view for a request.
  CONTROLLER = <<~RUBY
    class PricesController < ActionController::Base
      def show
        render(template: "prices/show", layout: false, locals: { amount: params[:amount].to_i })
      end
    end
  RUBY
  ROUTES = %(Rails.application.routes.draw { get "prices/:amount", to: "prices#show" }\n)
  REQUEST_TEST = <<~RUBY
    require "test_helper"

    class PriceRequestTest < ActionDispatch::IntegrationTest
      test "shows the discounted amount" do
        get("/prices/200")
        assert_equal("Large: 190", response.body)
        get("/prices/50")
        assert_equal("Small: 40", response.body)
      end
    end
  RUBY
  # What a request to the app needs in a test: no check of the host, and a key
  # for the sessions.
  REQUESTS = "config.hosts.clear\n    config.secret_key_base = \"key\""
  # Has ActionView read a view's file again at each render, as it does in a
  # development app.
  RELOADING = "config.action_view.cache_template_loading = false"
  public_constant(:CONFIG, :CONTROLLER, :EDITING_TEST, :RAILTIE, :RELOADING)
  public_constant(:REQUESTS, :REQUEST_TEST, :ROUTES, :SOURCE, :VIEW)
  private_constant(:CLEARING, :RENDER, :TEST, :VIEWS)

  # The test of the view, with the line that +mixin+ is, if any, in its class,
  # and +body+ as the lines of its method that renders the view.
  def self.test_file(mixin: nil, body: ["views = #{VIEWS}", RENDER])
    format(TEST, mixin: mixin && "\n  #{mixin}\n", body: body.join("\n    "))
  end

  # The test that has ActionView resolve the view again before each render, as
  # Rails does after the view's file changes.
  def self.clearing_test
    test_file(body: [CLEARING, "views = #{VIEWS}", RENDER])
  end

  # The test that renders the view in a thread that it starts, as a server does.
  def self.threaded_test
    test_file(body: ["Thread.new do", "  views = #{VIEWS}", "  #{RENDER}", "end.value"])
  end

  def self.files(test: test_file)
    {
      "app/views/prices/show.html.erb": SOURCE,
      "test/views/price_view_test.rb": test,
      ".config/pym/config.kdl": CONFIG,
    }
  end

  FILES = files.freeze
  public_constant(:FILES)
end
