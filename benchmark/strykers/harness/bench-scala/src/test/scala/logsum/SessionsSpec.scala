package logsum

import org.scalatest.funspec.AnyFunSpec
import Sessions.*
import Support.*

class SessionsSpec extends AnyFunSpec {
  private def session(host: String = "h", requests: Int = 1, first: Timestamp = stamp(), start: Long = 0, end: Long = 0): Session =
    Session(host, requests, first, start, end)

  describe("byHostThenTime") {
    it("sorts by host, then time, then line") {
      val a = entry(host = "a", lineNumber = 5)
      val b = entry(host = "b", lineNumber = 1)
      val early = entry(host = "a", lineNumber = 9, timestamp = stamp(second = 0))
      val sameTime = entry(host = "a", lineNumber = 6)
      assert(Seq(b, a, early, sameTime).sortWith(byHostThenTime(_, _) < 0).map(e => e.lineNumber) == Seq(9, 5, 6, 1))
    }
  }

  describe("startsNewSession") {
    val previous = entry(host = "a")

    it("starts one when there is no previous entry") {
      assert(startsNewSession(None, previous) == true)
    }

    it("starts one for another host") {
      assert(startsNewSession(Some(previous), entry(host = "b")) == true)
    }

    it("continues within the gap, ends included, and starts one past it") {
      assert(SESSION_GAP_SECONDS == 1800)
      def later(minute: Int, second: Int) =
        entry(host = "a", timestamp = stamp(hour = 14, minute = minute, second = second))
      assert(startsNewSession(Some(previous), later(25, 36)) == false)
      assert(startsNewSession(Some(previous), later(25, 37)) == true)
      assert(startsNewSession(Some(previous), entry(host = "a")) == false)
    }
  }

  describe("openSession and extendSession") {
    it("opens a session at an entry and extends it") {
      val opened = openSession(entry(host = "a"))
      assert(opened == Session(host = "a", requests = 1, first = stamp(), start = 1760104536, end = 1760104536))
      extendSession(opened, entry(timestamp = stamp(second = 46)))
      assert(opened.requests == 2)
      assert(opened.end == 1760104546)
    }
  }

  describe("findSessions") {
    it("groups each host's requests into sessions") {
      val entries = Seq(
        entry(host = "b", lineNumber = 1),
        entry(host = "a", lineNumber = 2, timestamp = stamp(hour = 10, minute = 0)),
        entry(host = "a", lineNumber = 3, timestamp = stamp(hour = 10, minute = 4)),
        entry(host = "a", lineNumber = 4, timestamp = stamp(hour = 14)),
      )
      val sessions = findSessions(entries)
      assert(sessions.map(s => (s.host, s.requests, s.end - s.start)) == Seq(
        ("a", 2, 240),
        ("a", 1, 0),
        ("b", 1, 0),
      ))
    }

    it("finds none in no entries") {
      assert(findSessions(Seq.empty) == Seq.empty)
    }
  }

  describe("longestFirst") {
    it("sorts by length, then requests, then host") {
      val sessions = Seq(
        session(host = "d", requests = 1, end = 10),
        session(host = "c", requests = 5, end = 5),
        session(host = "b", requests = 2, end = 5),
        session(host = "a", requests = 2, end = 5),
      )
      assert(sessions.sortWith(longestFirst(_, _) < 0).map(s => s.host) == Seq("d", "c", "a", "b"))
    }
  }
}
