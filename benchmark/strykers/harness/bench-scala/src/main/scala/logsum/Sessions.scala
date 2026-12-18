package logsum

import Timestamps.toEpochSeconds

object Sessions {
  val SESSION_GAP_SECONDS = 1800

  def byHostThenTime(a: LogEntry, b: LogEntry): Long = {
    if (a.host != b.host) {
      return Format.localeCompare(a.host, b.host)
    }
    val gap = toEpochSeconds(a.timestamp) - toEpochSeconds(b.timestamp)
    if (gap != 0) gap else a.lineNumber - b.lineNumber
  }

  def startsNewSession(previous: Option[LogEntry], entry: LogEntry): Boolean = {
    if (previous.isEmpty || previous.get.host != entry.host) {
      return true
    }
    val gap = toEpochSeconds(entry.timestamp) - toEpochSeconds(previous.get.timestamp)
    gap > SESSION_GAP_SECONDS
  }

  def openSession(entry: LogEntry): Session = {
    val start = toEpochSeconds(entry.timestamp)
    Session(host = entry.host, requests = 1, first = entry.timestamp, start = start, end = start)
  }

  def extendSession(session: Session, entry: LogEntry): Unit = {
    session.requests += 1
    session.end = toEpochSeconds(entry.timestamp)
  }

  def findSessions(entries: Seq[LogEntry]): Seq[Session] = {
    val sessions = scala.collection.mutable.ArrayBuffer.empty[Session]
    var previous: Option[LogEntry] = None
    for (entry <- Stats.stableSort(entries, byHostThenTime)) {
      if (startsNewSession(previous, entry)) {
        sessions += openSession(entry)
      } else {
        extendSession(sessions.last, entry)
      }
      previous = Some(entry)
    }
    sessions.toSeq
  }

  def longestFirst(a: Session, b: Session): Long = {
    val lengthA = a.end - a.start
    val lengthB = b.end - b.start
    if (lengthA != lengthB) {
      return lengthB - lengthA
    }
    if (a.requests != b.requests) {
      return b.requests - a.requests
    }
    Format.localeCompare(a.host, b.host)
  }
}
