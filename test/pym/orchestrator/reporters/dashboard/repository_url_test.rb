# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/dashboard/failure"
require "pym/orchestrator/reporters/dashboard/repository_url"

module PokaYokeMutation
  # Checks the host that CircleCI's repository address gives, in each form that
  # CircleCI writes it and each that Git does.
  class DashboardRepositoryUrlTest < Minitest::Test
    parallelize_me!

    def test_the_address_gives_the_same_host_in_each_form
      urls = %w[
        https://github.com/acme/shop
        git@github.com:acme/shop.git
        ssh://git@github.com/acme/shop.git
        ssh://git@github.com:22/acme/shop.git
        https://github.com:8443/acme/shop
      ]

      assert_equal(%w[github.com] * urls.size, urls.map { |url| host(url) })
    end

    def test_the_host_has_no_user_and_no_password
      assert_equal("github.com", host("https://user:secret@github.com/acme/shop"))
    end

    def test_an_address_with_no_host_is_a_failure_that_gives_the_address
      ["https:///acme/shop", "git@:acme/shop", "acme/shop", "https://a b/c"].each do |url|
        error = assert_raises(Orchestrator::Reporters::Dashboard::Failure) { host(url) }

        assert_equal(%(The environment variable "CIRCLE_REPOSITORY_URL" has no host: #{url.inspect}.), error.message)
      end
    end

    private def host(url)
      Orchestrator::Reporters::Dashboard::RepositoryUrl.new(url).host
    end
  end
end
