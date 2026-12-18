import { toEpochSeconds } from "./timestamp.js";
import type { LogEntry, Session } from "./types.js";

export const SESSION_GAP_SECONDS = 1800;

export function byHostThenTime(a: LogEntry, b: LogEntry): number {
  if (a.host !== b.host) {
    return a.host.localeCompare(b.host);
  }
  const gap = toEpochSeconds(a.timestamp) - toEpochSeconds(b.timestamp);
  return gap !== 0 ? gap : a.lineNumber - b.lineNumber;
}

export function startsNewSession(previous: LogEntry | null, entry: LogEntry): boolean {
  if (previous === null || previous.host !== entry.host) {
    return true;
  }
  const gap = toEpochSeconds(entry.timestamp) - toEpochSeconds(previous.timestamp);
  return gap > SESSION_GAP_SECONDS;
}

export function openSession(entry: LogEntry): Session {
  const start = toEpochSeconds(entry.timestamp);
  return { host: entry.host, requests: 1, first: entry.timestamp, start, end: start };
}

export function extendSession(session: Session, entry: LogEntry): void {
  session.requests += 1;
  session.end = toEpochSeconds(entry.timestamp);
}

export function findSessions(entries: LogEntry[]): Session[] {
  const sessions: Session[] = [];
  let previous: LogEntry | null = null;
  for (const entry of [...entries].sort(byHostThenTime)) {
    if (startsNewSession(previous, entry)) {
      sessions.push(openSession(entry));
    } else {
      extendSession(sessions[sessions.length - 1] as Session, entry);
    }
    previous = entry;
  }
  return sessions;
}

export function longestFirst(a: Session, b: Session): number {
  const lengthA = a.end - a.start;
  const lengthB = b.end - b.start;
  if (lengthA !== lengthB) {
    return lengthB - lengthA;
  }
  if (a.requests !== b.requests) {
    return b.requests - a.requests;
  }
  return a.host.localeCompare(b.host);
}
