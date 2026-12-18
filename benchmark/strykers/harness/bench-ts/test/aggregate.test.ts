import { describe, expect, it } from "vitest";
import {
  byCountThenKey,
  byKey,
  byLargest,
  bySlowest,
  countBy,
  isFailure,
  minuteLabel,
  pathOf,
  rateBy,
  statusClass,
  sumBy,
  summarize,
  timingBy,
  topEntries,
} from "../src/aggregate.js";
import { entry, stamp } from "./support.js";

describe("countBy", () => {
  it("counts entries by key, in order of first appearance", () => {
    expect(countBy([entry({ path: "/b" }), entry({ path: "/a" }), entry({ path: "/b" })], (e) => e.path)).toEqual([
      { key: "/b", count: 2 },
      { key: "/a", count: 1 },
    ]);
  });

  it("returns nothing for no entries", () => {
    expect(countBy([], (e) => e.path)).toEqual([]);
  });
});

describe("sorting", () => {
  it("sorts counts by count, then key", () => {
    const counts = [
      { key: "b", count: 1 },
      { key: "a", count: 1 },
      { key: "c", count: 3 },
    ];
    expect([...counts].sort(byCountThenKey).map((c) => c.key)).toEqual(["c", "a", "b"]);
  });

  it("sorts counts by key", () => {
    expect(byKey({ key: "a", count: 9 }, { key: "b", count: 1 })).toBeLessThan(0);
    expect(byKey({ key: "b", count: 1 }, { key: "a", count: 9 })).toBeGreaterThan(0);
    expect(byKey({ key: "a", count: 1 }, { key: "a", count: 2 })).toBe(0);
  });

  it("sorts entries by seconds, slowest first, then by line", () => {
    const a = entry({ lineNumber: 1, seconds: 1 });
    const b = entry({ lineNumber: 2, seconds: 2 });
    const c = entry({ lineNumber: 3, seconds: 2 });
    expect([a, c, b].sort(bySlowest).map((e) => e.lineNumber)).toEqual([2, 3, 1]);
  });

  it("sorts entries by bytes, largest first, then by line", () => {
    const a = entry({ lineNumber: 1, bytes: 1 });
    const b = entry({ lineNumber: 2, bytes: 2 });
    const c = entry({ lineNumber: 3, bytes: 2 });
    expect([a, c, b].sort(byLargest).map((e) => e.lineNumber)).toEqual([2, 3, 1]);
  });
});

describe("topEntries", () => {
  it("returns a limited, sorted copy", () => {
    const entries = [entry({ lineNumber: 1, seconds: 1 }), entry({ lineNumber: 2, seconds: 3 }), entry({ lineNumber: 3, seconds: 2 })];
    expect(topEntries(entries, bySlowest, 2).map((e) => e.lineNumber)).toEqual([2, 3]);
    expect(entries.map((e) => e.lineNumber)).toEqual([1, 2, 3]);
  });
});

describe("small helpers", () => {
  it("names the status class", () => {
    expect(statusClass(entry({ status: 404 }))).toBe("4xx");
    expect(statusClass(entry({ status: 200 }))).toBe("2xx");
    expect(statusClass(entry({ status: 599 }))).toBe("5xx");
  });

  it("calls 500 and above a failure", () => {
    expect(isFailure(entry({ status: 500 }))).toBe(true);
    expect(isFailure(entry({ status: 499 }))).toBe(false);
  });

  it("labels the minute", () => {
    expect(minuteLabel(entry())).toBe("2025-10-10 13:55");
  });

  it("normalizes and limits a path on request", () => {
    const e = entry({ path: "/users/42/edit" });
    expect(pathOf(e, false, 0)).toBe("/users/42/edit");
    expect(pathOf(e, true, 0)).toBe("/users/:id/edit");
    expect(pathOf(e, false, 1)).toBe("/users/*");
    expect(pathOf(e, true, 2)).toBe("/users/:id/*");
  });
});

describe("sumBy", () => {
  it("adds bytes by key", () => {
    const entries = [entry({ path: "/a", bytes: 5 }), entry({ path: "/b", bytes: 1 }), entry({ path: "/a", bytes: 7 })];
    expect(sumBy(entries, (e) => e.path)).toEqual([
      { key: "/a", count: 12 },
      { key: "/b", count: 1 },
    ]);
  });
});

describe("rateBy", () => {
  it("counts requests and server errors by key, sorted by key", () => {
    const entries = [
      entry({ path: "/b", status: 500 }),
      entry({ path: "/a", status: 200 }),
      entry({ path: "/b", status: 404 }),
      entry({ path: "/b", status: 503 }),
    ];
    expect(rateBy(entries, (e) => e.path)).toEqual([
      { key: "/a", total: 1, failures: 0 },
      { key: "/b", total: 3, failures: 2 },
    ]);
  });
});

describe("timingBy", () => {
  it("gives the mean and maximum, slowest mean first", () => {
    const entries = [
      entry({ path: "/a", seconds: 1 }),
      entry({ path: "/b", seconds: 4 }),
      entry({ path: "/a", seconds: 3 }),
      entry({ path: "/c", seconds: 2 }),
    ];
    expect(timingBy(entries, (e) => e.path)).toEqual([
      { key: "/b", requests: 1, mean: 4, max: 4 },
      { key: "/a", requests: 2, mean: 2, max: 3 },
      { key: "/c", requests: 1, mean: 2, max: 2 },
    ]);
  });
});

describe("summarize", () => {
  const entries = [
    entry({ lineNumber: 1, path: "/a", status: 200, bytes: 100, seconds: 0.5, method: "GET", host: "h1", agent: "Googlebot", referer: "https://x.example/p", timestamp: stamp({ hour: 9 }) }),
    entry({ lineNumber: 2, path: "/a", status: 500, bytes: 300, seconds: 2, method: "POST", host: "h2", agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/1", timestamp: stamp({ hour: 10 }) }),
    entry({ lineNumber: 3, path: "/u/7/x", status: 404, bytes: 50, seconds: 1, method: "GET", host: "h1", timestamp: stamp({ hour: 10 }) }),
  ];
  const errors = [{ lineNumber: 9, message: "bad" }];

  it("summarizes the entries", () => {
    const result = summarize(entries, errors, 2, "hour", false, 0);
    expect(result.total).toBe(3);
    expect(result.bytes).toBe(450);
    expect(result.statuses).toEqual([
      { key: "200", count: 1 },
      { key: "404", count: 1 },
      { key: "500", count: 1 },
    ]);
    expect(result.classes.map((c) => c.key)).toEqual(["2xx", "4xx", "5xx"]);
    expect(result.methods).toEqual([
      { key: "GET", count: 2 },
      { key: "POST", count: 1 },
    ]);
    expect(result.paths).toEqual([
      { key: "/a", count: 2 },
      { key: "/u/7/x", count: 1 },
    ]);
    expect(result.hosts).toEqual([
      { key: "h1", count: 2 },
      { key: "h2", count: 1 },
    ]);
    expect(result.agents).toEqual([
      { key: "bot", count: 1 },
      { key: "Chrome", count: 1 },
      { key: "none", count: 1 },
    ]);
    expect(result.systems).toEqual([
      { key: "unknown", count: 2 },
      { key: "Windows", count: 1 },
    ]);
    expect(result.buckets).toEqual([
      { key: "2025-10-10 09:00", count: 1 },
      { key: "2025-10-10 10:00", count: 2 },
    ]);
    expect(result.weekdays).toEqual([{ key: "Fri", count: 3 }]);
    expect(result.kinds).toEqual([
      { key: "other", count: 3 },
    ]);
    expect(result.referers).toEqual([
      { key: "direct", count: 2 },
      { key: "x.example", count: 1 },
    ]);
    expect(result.bandwidth).toEqual([
      { key: "/a", count: 400 },
      { key: "/u/7/x", count: 50 },
    ]);
    expect(result.peaks.map((p) => p.count)).toEqual([2, 1]);
    expect(result.rates).toEqual([
      { key: "2025-10-10 09:00", total: 1, failures: 0 },
      { key: "2025-10-10 10:00", total: 2, failures: 1 },
    ]);
    expect(result.sessions.map((s) => [s.host, s.requests])).toEqual([["h1", 1], ["h1", 1]]);
    expect(result.timings.map((t) => t.key)).toEqual(["/a", "/u/7/x"]);
    expect(result.latency.count).toBe(3);
    expect(result.slowest.map((e) => e.lineNumber)).toEqual([2, 3]);
    expect(result.largest.map((e) => e.lineNumber)).toEqual([2, 1]);
    expect(result.errors).toBe(errors);
  });

  it("normalizes paths, limits their depth, and buckets by the given unit", () => {
    const result = summarize(entries, [], 5, "day", true, 2);
    expect(result.paths).toEqual([
      { key: "/a", count: 2 },
      { key: "/u/:id/*", count: 1 },
    ]);
    expect(result.bandwidth.map((b) => b.key)).toEqual(["/a", "/u/:id/*"]);
    expect(result.timings.map((t) => t.key)).toEqual(["/a", "/u/:id/*"]);
    expect(result.buckets).toEqual([{ key: "2025-10-10", count: 3 }]);
    expect(result.rates.map((r) => r.key)).toEqual(["2025-10-10"]);
  });

  it("summarizes nothing", () => {
    const result = summarize([], [], 5, "hour", false, 0);
    expect(result.total).toBe(0);
    expect(result.bytes).toBe(0);
    expect(result.latency.count).toBe(0);
    expect(result.slowest).toEqual([]);
  });
});
