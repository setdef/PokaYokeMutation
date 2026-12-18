# frozen_string_literal: true

require_relative("../support/rails_project")
require_relative("../support/rails_view_files")
require_relative("../test_helper")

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
      assert_judged(rails_run(app: rails_view_app))
    end

    # The app's test helper turns on Rails' forked workers, and `pym` never
    # starts them, so only a class that Minitest runs in parallel by itself
    # depends on how the adapter runs the poka-yokes.
    def test_a_view_rendered_in_a_test_class_that_minitest_runs_in_parallel_has_its_red_rabbits_judged_by_the_poka_yoke
      assert_judged(rails_run(app: rails_view_app(test: RailsViewFiles.test_file(mixin: "parallelize_me!"))))
    end

    def test_a_view_rendered_in_an_isolated_test_has_its_red_rabbits_judged_by_the_poka_yoke
      isolated = RailsViewFiles.test_file(mixin: "include ActiveSupport::Testing::Isolation")

      assert_judged(rails_run(app: rails_view_app(test: isolated)))
    end

    def test_a_view_rendered_in_a_thread_has_its_red_rabbits_judged_by_the_poka_yoke
      assert_judged(rails_run(app: rails_view_app(test: RailsViewFiles.threaded_test)))
    end

    def test_a_view_rendered_for_a_request_has_its_red_rabbits_judged_by_the_poka_yoke
      requests = {
        "app/controllers/prices_controller.rb": RailsViewFiles::CONTROLLER,
        "config/routes.rb": RailsViewFiles::ROUTES,
      }
      app = rails_view_app(test: RailsViewFiles::REQUEST_TEST, configuration: RailsViewFiles::REQUESTS, **requests)

      assert_judged(rails_run(app:))
    end

    def test_a_view_that_actionview_resolves_again_before_each_render_has_its_red_rabbits_judged_by_the_poka_yoke
      app = rails_view_app(test: RailsViewFiles.clearing_test, configuration: RailsViewFiles::RELOADING)

      assert_judged(rails_run(app:))
    end

    def test_a_view_that_its_poka_yoke_edits_and_renders_again_stops_the_verification_and_says_why
      app = rails_view_app(test: RailsViewFiles::EDITING_TEST, configuration: RailsViewFiles::RELOADING)
      outcome = rails_run(app:)

      assert_equal(2, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      assert_includes(outcome.err, "rendered these templates from their text and not from their instrumented text")
    end

    private def assert_judged(outcome)
      assert_equal(0, outcome.status, outcome.err)
      refute_bug_report(outcome.err)
      assert_equal({ "amount + 10": "Killed", "amount >= 100": "Survived" }, statuses_in(outcome))
    end

    private def statuses_in(outcome)
      red_rabbits = outcome.report["files"][RailsViewFiles::VIEW]["mutants"]
      statuses = red_rabbits.to_h { |red_rabbit| [red_rabbit["replacement"].to_sym, red_rabbit["status"]] }
      statuses.slice(:"amount + 10", :"amount >= 100")
    end

    # The app with the view and the +test+ that renders it, the +configuration+
    # that its application adds, and the other files in +changes+.
    private def rails_view_app(test: RailsViewFiles.test_file, configuration: nil, **changes)
      app = rails_app
      added = configuration && "\n    #{configuration}"
      application = app[:"config/application.rb"].sub("require \"rails\"", RailsViewFiles::RAILTIE)
      application = application.sub("config.eager_load = false", "config.eager_load = false#{added}")
      files = RailsViewFiles.files(test:)
      app.merge(files, "config/application.rb": application, **changes)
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
