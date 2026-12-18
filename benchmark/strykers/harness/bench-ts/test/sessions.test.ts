import { describe, expect, it } from "vitest";
import {
  SESSION_GAP_SECONDS,
  byHostThenTime,
  extendSession,
  findSessions,
  longestFirst,
  openSession,
  startsNewSession,
} from "../src/sessions.js";
import type { Session } from "../src/types.js";
import { entry, stamp } from "./support.js";

function session(overrides: Partial<Session> = {}): Session {
  return { host: "h", requests: 1, first: stamp(), start: 0, end: 0, ...overrides };
}

describe("byHostThenTime", () => {
  it("sorts by host, then time, then line", () => {
    const a = entry({ host: "a", lineNumber: 5 });
    const b = entry({ host: "b", lineNumber: 1 });
    const early = entry({ host: "a", lineNumber: 9, timestamp: stamp({ second: 0 }) });
    const sameTime = entry({ host: "a", lineNumber: 6 });
    expect([b, a, early, sameTime].sort(byHostThenTime).map((e) => e.lineNumber)).toEqual([9, 5, 6, 1]);
  });
});

describe("startsNewSession", () => {
  const previous = entry({ host: "a" });

  it("starts one when there is no previous entry", () => {
    expect(startsNewSession(null, previous)).toBe(true);
  });

  it("starts one for another host", () => {
    expect(startsNewSession(previous, entry({ host: "b" }))).toBe(true);
  });

  it("continues within the gap, ends included, and starts one past it", () => {
    expect(SESSION_GAP_SECONDS).toBe(1800);
    const later = (minute: number, second: number) =>
      entry({ host: "a", timestamp: stamp({ hour: 14, minute, second }) });
    expect(startsNewSession(previous, later(25, 36))).toBe(false);
    expect(startsNewSession(previous, later(25, 37))).toBe(true);
    expect(startsNewSession(previous, entry({ host: "a" }))).toBe(false);
  });
});

describe("openSession and extendSession", () => {
  it("opens a session at an entry and extends it", () => {
    const opened = openSession(entry({ host: "a" }));
    expect(opened).toEqual({ host: "a", requests: 1, first: stamp(), start: 1760104536, end: 1760104536 });
    extendSession(opened, entry({ timestamp: stamp({ second: 46 }) }));
    expect(opened.requests).toBe(2);
    expect(opened.end).toBe(1760104546);
  });
});

describe("findSessions", () => {
  it("groups each host's requests into sessions", () => {
    const entries = [
      entry({ host: "b", lineNumber: 1 }),
      entry({ host: "a", lineNumber: 2, timestamp: stamp({ hour: 10, minute: 0 }) }),
      entry({ host: "a", lineNumber: 3, timestamp: stamp({ hour: 10, minute: 4 }) }),
      entry({ host: "a", lineNumber: 4, timestamp: stamp({ hour: 14 }) }),
    ];
    const sessions = findSessions(entries);
    expect(sessions.map((s) => [s.host, s.requests, s.end - s.start])).toEqual([
      ["a", 2, 240],
      ["a", 1, 0],
      ["b", 1, 0],
    ]);
  });

  it("finds none in no entries", () => {
    expect(findSessions([])).toEqual([]);
  });
});

describe("longestFirst", () => {
  it("sorts by length, then requests, then host", () => {
    const sessions = [
      session({ host: "d", requests: 1, end: 10 }),
      session({ host: "c", requests: 5, end: 5 }),
      session({ host: "b", requests: 2, end: 5 }),
      session({ host: "a", requests: 2, end: 5 }),
    ];
    expect(sessions.sort(longestFirst).map((s) => s.host)).toEqual(["d", "c", "a", "b"]);
  });
});
