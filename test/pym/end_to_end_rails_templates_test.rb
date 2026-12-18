# frozen_string_literal: true

require_relative("../support/rails_project")
require_relative("../test_helper")

# The files that a Rails app adds to render a view through ActionView: the
# view, a test that renders it, and a configuration whose scope is the view
# alone. ActionView takes the encoding tag out of the view's text before its
# engine reads it, so the engine's text matches no template's, and only the
# handler's hook can serve the instrumented view.
module RailsViewFiles
  VIEW = "app/views/prices/show.html.erb"
  RAILTIE = "require \"rails\"\nrequire \"action_controller/railtie\""
  FILES = {
    "app/views/prices/show.html.erb": "<%# encoding: utf-8 %>" \
      "<% if amount > 100 %>Large<% else %>Small<% end %>: <%= amount - 10 %>",
    "test/views/price_view_test.rb": <<~RUBY,
      require "test_helper"

      class PriceViewTest < ActiveSupport::TestCase
        test "shows the discounted amount" do
          assert_equal("Large: 190", render_price(200))
          assert_equal("Small: 40", render_price(50))
        end

        def render_price(amount)
          views = ActionView::Base.with_empty_template_cache.with_view_paths([Rails.root.join("app/views").to_s])
          views.render(template: "prices/show", locals: { amount: })
        end
      end
    RUBY
    ".config/pym/config.kdl": %(scope "app/views/**/*.erb"\nreporters json\n),
  }.freeze
  public_constant(:FILES, :RAILTIE, :VIEW)
end

begin
  require("herb")
rescue LoadError
  # Herb doesn't install on Windows.
end

if defined?(Herb)
  # Runs `pym verify` as a user runs it on a Rails app whose poka-yoke renders
  # a view through ActionView: the view's red rabbits get their controls and
  # judgments only if ActionView compiles the instrumented template.
  class EndToEndRailsTemplatesTest < Minitest::Test
    include RailsProject

    parallelize_me!

    def test_a_view_rendered_through_actionview_has_its_red_rabbits_judged_by_the_poka_yoke
      outcome = rails_run(app: rails_view_app)

      assert_equal(0, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      assert_equal({ "amount + 10": "Killed", "amount >= 100": "Survived" }, statuses_in(outcome))
    end

    private def statuses_in(outcome)
      red_rabbits = outcome.report["files"][RailsViewFiles::VIEW]["mutants"]
      statuses = red_rabbits.to_h { |red_rabbit| [red_rabbit["replacement"].to_sym, red_rabbit["status"]] }
      statuses.slice(:"amount + 10", :"amount >= 100")
    end

    private def rails_view_app
      app = rails_app
      application = app[:"config/application.rb"].sub("require \"rails\"", RailsViewFiles::RAILTIE)
      app.merge(RailsViewFiles::FILES, "config/application.rb": application)
    end
  end
else
  # Runs `pym verify` as a user runs it on the same app where Herb doesn't
  # load, as on Windows: the verification stops before any red rabbit runs.
  class EndToEndRailsTemplatesRefusedTest < Minitest::Test
    include RailsProject

    parallelize_me!

    def test_a_view_in_the_scope_stops_the_verification_and_says_why
      outcome = rails_run(app: rails_app.merge(RailsViewFiles::FILES))

      assert_equal(2, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      assert_includes(outcome.err, "pym can't make red rabbits from ERB templates on Windows")
    end
  end
end
