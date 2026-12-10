# frozen_string_literal: true

require_relative("../../support/real_time_server_case")

# Checks what the report's server answers over real sockets on the loopback
# interface: the page, a refusal, and the events as the run sends them.
class LiveLogServerServerTest < Minitest::Test
  parallelize_me!

  include RealTimeServerCase

  def test_it_answers_the_page_and_closes_the_connection
    answer = heard(connect("/#{TOKEN}/"), "never")

    assert(answer.start_with?("HTTP/1.1 200 OK\r\n"))
    assert(answer.end_with?("\r\n\r\n<p>report</p>"))
  end

  def test_it_refuses_a_request_for_another_host
    assert(heard(connect("/#{TOKEN}/", host: "attacker.example:#{@port}"), "never").start_with?("HTTP/1.1 403"))
  end

  def test_a_page_hears_the_events_from_before_it_and_then_each_as_the_run_sends_it
    @run.puts('{"id":"1","status":"Killed"}')
    @server.step(0.02)
    events = connect("/#{TOKEN}/events")

    assert_includes(heard(events, '"1"'), "event: mutant-tested\ndata: {\"id\":\"1\",\"status\":\"Killed\"}\n\n")
    @run.puts('{"id":"2","status":"Survived"}')

    assert_includes(heard(events, '"2"'), "data: {\"id\":\"2\",\"status\":\"Survived\"}\n\n")
  end

  def test_a_connection_that_sends_no_whole_head_within_ten_seconds_is_closed
    late = socket
    late.write("GET /")
    2.times { @server.step(0.02) }
    @clock.advance(10)
    @server.step(0.02)
    heard(late, "never")

    assert_nil(late.read_nonblock(1, exception: false))
  end

  def test_its_wait_lasts_until_the_nearest_deadline
    socket
    @server.step(0.02)
    @clock.advance(9.5)

    assert_in_delta(0.5, @server.wait, 0.001)
  end

  def test_with_nothing_to_wait_for_it_waits_for_ever
    assert_nil(@server.wait)
  end
end
