import { describe, expect, it } from "vitest";
import { UsageError } from "../src/errors.js";
import {
  applyFilters,
  buildFilters,
  checkStatusPattern,
  matchesAgent,
  matchesHost,
  matchesMethod,
  matchesPath,
  matchesRange,
  matchesSpeed,
  matchesStatus,
  matches,
  parseHostList,
  parseMethodList,
  parseMinSeconds,
  parseStatusList,
} from "../src/filters.js";
import type { Filters } from "../src/types.js";
import { entry, options, stamp } from "./support.js";

function filters(overrides: Partial<Filters> = {}): Filters {
  return { methods: [], statuses: [], hosts: [], pathPrefix: "", minSeconds: 0, noBots: false, since: null, until: null, ...overrides };
}

describe("checkStatusPattern", () => {
  it("accepts a code or a class", () => {
    expect(checkStatusPattern("404")).toBe("404");
    expect(checkStatusPattern("5xx")).toBe("5xx");
    expect(checkStatusPattern("100")).toBe("100");
    expect(checkStatusPattern("599")).toBe("599");
  });

  it.each(["", "6xx", "0xx", "600", "99", "4x", "40x", "xx", "4XX", "4044", "a404", " 404"])("rejects %j", (text) => {
    expect(() => checkStatusPattern(text)).toThrow(new UsageError(`bad status "${text}"; write 404 or 4xx`));
  });
});

describe("list parsers", () => {
  it("splits statuses", () => {
    expect(parseStatusList("404,5xx")).toEqual(["404", "5xx"]);
    expect(() => parseStatusList("404,abc")).toThrow(UsageError);
  });

  it("upcases methods", () => {
    expect(parseMethodList("get,Post")).toEqual(["GET", "POST"]);
  });

  it("lowercases hosts", () => {
    expect(parseHostList("A.example,10.0.0.1")).toEqual(["a.example", "10.0.0.1"]);
  });
});

describe("parseMinSeconds", () => {
  it("reads a non-negative number", () => {
    expect(parseMinSeconds("0")).toBe(0);
    expect(parseMinSeconds("1.5")).toBe(1.5);
  });

  it.each(["", "  ", "-1", "x", "Infinity", "NaN"])("rejects %j", (text) => {
    expect(() => parseMinSeconds(text)).toThrow(
      new UsageError(`--slower-than must be a number of seconds, not "${text}"`),
    );
  });
});

describe("matchesStatus", () => {
  it("matches everything when there are no patterns", () => {
    expect(matchesStatus(404, [])).toBe(true);
  });

  it("matches a code exactly", () => {
    expect(matchesStatus(404, ["404"])).toBe(true);
    expect(matchesStatus(405, ["404"])).toBe(false);
    expect(matchesStatus(404, ["200", "404"])).toBe(true);
  });

  it("matches a class by its first digit", () => {
    expect(matchesStatus(503, ["5xx"])).toBe(true);
    expect(matchesStatus(403, ["5xx"])).toBe(false);
    expect(matchesStatus(200, ["5xx", "2xx"])).toBe(true);
  });
});

describe("matchesMethod, matchesHost, matchesPath, matchesSpeed, matchesAgent", () => {
  it("matches a method", () => {
    expect(matchesMethod("GET", [])).toBe(true);
    expect(matchesMethod("GET", ["GET"])).toBe(true);
    expect(matchesMethod("GET", ["POST"])).toBe(false);
  });

  it("matches a host", () => {
    expect(matchesHost("a", [])).toBe(true);
    expect(matchesHost("a", ["a", "b"])).toBe(true);
    expect(matchesHost("c", ["a", "b"])).toBe(false);
  });

  it("matches a path prefix", () => {
    expect(matchesPath("/api/x", "")).toBe(true);
    expect(matchesPath("/api/x", "/api")).toBe(true);
    expect(matchesPath("/x/api", "/api")).toBe(false);
  });

  it("matches a speed, ends included", () => {
    expect(matchesSpeed(1, 1)).toBe(true);
    expect(matchesSpeed(0.9, 1)).toBe(false);
    expect(matchesSpeed(2, 1)).toBe(true);
  });

  it("drops bots only when asked", () => {
    expect(matchesAgent("Googlebot", false)).toBe(true);
    expect(matchesAgent("Googlebot", true)).toBe(false);
    expect(matchesAgent("Chrome/1", true)).toBe(true);
  });
});

describe("matchesRange", () => {
  const e = entry();

  it("matches with no bounds", () => {
    expect(matchesRange(e, filters())).toBe(true);
  });

  it("includes the since bound and excludes the until bound", () => {
    expect(matchesRange(e, filters({ since: stamp() }))).toBe(true);
    expect(matchesRange(e, filters({ since: stamp({ second: 37 }) }))).toBe(false);
    expect(matchesRange(e, filters({ until: stamp() }))).toBe(false);
    expect(matchesRange(e, filters({ until: stamp({ second: 37 }) }))).toBe(true);
  });

  it("checks both bounds together", () => {
    expect(matchesRange(e, filters({ since: stamp({ hour: 13 }), until: stamp({ hour: 14 }) }))).toBe(true);
    expect(matchesRange(e, filters({ since: stamp({ hour: 10 }), until: stamp({ hour: 11 }) }))).toBe(false);
  });
});

describe("buildFilters", () => {
  it("copies the options and leaves empty times as null", () => {
    expect(buildFilters(options({ methods: ["GET"], statuses: ["5xx"], hosts: ["h"], pathPrefix: "/a", minSeconds: 2, noBots: true }))).toEqual({
      methods: ["GET"],
      statuses: ["5xx"],
      hosts: ["h"],
      pathPrefix: "/a",
      minSeconds: 2,
      noBots: true,
      since: null,
      until: null,
    });
  });

  it("parses the times", () => {
    const built = buildFilters(options({ since: "2025-10-10", until: "2025-10-11T01:02:03" }));
    expect(built.since).toEqual(stamp({ hour: 0, minute: 0, second: 0 }));
    expect(built.until).toEqual(stamp({ day: 11, hour: 1, minute: 2, second: 3 }));
  });

  it("rejects a bad time", () => {
    expect(() => buildFilters(options({ since: "soon" }))).toThrow(UsageError);
    expect(() => buildFilters(options({ until: "soon" }))).toThrow(UsageError);
  });
});

describe("matches and applyFilters", () => {
  it("requires every filter to match", () => {
    const e = entry({ method: "GET", status: 500, host: "h", path: "/api/x", seconds: 2, agent: "Chrome/1" });
    const all = filters({ methods: ["GET"], statuses: ["5xx"], hosts: ["h"], pathPrefix: "/api", minSeconds: 1, noBots: true, since: stamp({ hour: 0 }) });
    expect(matches(e, all)).toBe(true);
    expect(matches(e, { ...all, methods: ["POST"] })).toBe(false);
    expect(matches(e, { ...all, statuses: ["4xx"] })).toBe(false);
    expect(matches(e, { ...all, hosts: ["x"] })).toBe(false);
    expect(matches(e, { ...all, pathPrefix: "/x" })).toBe(false);
    expect(matches(e, { ...all, minSeconds: 3 })).toBe(false);
    expect(matches({ ...e, agent: "bot" }, all)).toBe(false);
    expect(matches(e, { ...all, since: stamp({ hour: 14 }) })).toBe(false);
  });

  it("keeps the matching entries in order", () => {
    const entries = [entry({ lineNumber: 1, status: 200 }), entry({ lineNumber: 2, status: 500 }), entry({ lineNumber: 3, status: 502 })];
    expect(applyFilters(entries, filters({ statuses: ["5xx"] })).map((e) => e.lineNumber)).toEqual([2, 3]);
  });
});
