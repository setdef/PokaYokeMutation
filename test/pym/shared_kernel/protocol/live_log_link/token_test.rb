# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/protocol/live_log_link/token"

module PokaYokeMutation
  # Checks the secret that each path of the report starts with.
  class LiveLogTokenTest < Minitest::Test
    parallelize_me!

    Token = SharedKernel::Protocol::LiveLogLink::Token
    private_constant(:Token)

    def test_its_path_is_the_token_between_slashes_with_what_follows
      assert_equal(["/t0k3n/", "/t0k3n/events"], [Token.new("t0k3n").path, Token.new("t0k3n").path("events")])
    end

    def test_only_the_path_itself_leads_to_what_follows_the_token
      token = Token.new("t0k3n")

      assert(token.leads?("/t0k3n/events", "events"))
      ["/t0k3n/event", "/t0k3n/eventz", "/t0k3m/events", "/t0k3n/events/", ""].each do |target|
        refute(token.leads?(target, "events"), target)
      end
    end
  end
end
