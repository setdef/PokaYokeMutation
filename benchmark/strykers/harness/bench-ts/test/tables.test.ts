import { describe, expect, it } from "vitest";
import { SECTIONS } from "../src/options.js";
import {
  TITLES,
  bandwidthTable,
  buildTable,
  buildTables,
  countTable,
  errorTable,
  largeTable,
  latencyTable,
  rateTable,
  requestText,
  sessionTable,
  slowTable,
  statusTable,
  timingTable,
} from "../src/tables.js";
import { entry, latency, stamp, summary } from "./support.js";

const counts = [
  { key: "a", count: 6 },
  { key: "b", count: 3 },
  { key: "c", count: 1 },
];

describe("countTable", () => {
  it("lists keys, counts, shares, and a chart", () => {
    expect(countTable("path", counts, 10, 10, 1)).toEqual({
      name: "path",
      title: "Requests by path",
      headers: ["key", "requests", "share", "chart"],
      rows: [
        ["a", "6", "60.0%", "####################"],
        ["b", "3", "30.0%", "##########"],
        ["c", "1", "10.0%", "###"],
      ],
    });
  });

  it("shows only the first rows up to the limit", () => {
    expect(countTable("path", counts, 10, 2, 1).rows.map((r) => r[0])).toEqual(["a", "b"]);
  });

  it("hides rows below the minimum count, before the limit", () => {
    expect(countTable("path", counts, 10, 5, 3).rows.map((r) => r[0])).toEqual(["a", "b"]);
    expect(countTable("path", counts, 10, 1, 3).rows.map((r) => r[0])).toEqual(["a"]);
  });

  it("scales the chart to the rows shown", () => {
    expect(countTable("path", counts, 10, 5, 1).rows[2]?.[3]).toBe("###");
    expect(countTable("path", [{ key: "x", count: 1 }], 1, 5, 1).rows[0]?.[3]).toBe("#".repeat(20));
  });

  it("handles no rows", () => {
    expect(countTable("path", [], 0, 5, 1).rows).toEqual([]);
  });
});

describe("statusTable", () => {
  it("adds the text of each status", () => {
    const table = statusTable([{ key: "404", count: 1 }, { key: "418", count: 1 }], 2, 5, 1);
    expect(table.name).toBe("status");
    expect(table.rows.map((r) => r[0])).toEqual(["404 Not Found", "418"]);
  });
});

describe("requestText", () => {
  it("joins method and path", () => {
    expect(requestText(entry({ method: "POST", path: "/x" }))).toBe("POST /x");
  });
});

describe("slowTable and largeTable", () => {
  const entries = [entry({ lineNumber: 4, seconds: 2.5, bytes: 2048, status: 500, method: "POST", path: "/x" })];

  it("lists the slow requests", () => {
    expect(slowTable(entries)).toEqual({
      name: "slow",
      title: "Slowest requests",
      headers: ["line", "time", "request", "status"],
      rows: [["4", "2.50 s", "POST /x", "500"]],
    });
  });

  it("lists the large responses", () => {
    expect(largeTable(entries)).toEqual({
      name: "large",
      title: "Largest responses",
      headers: ["line", "size", "request", "status"],
      rows: [["4", "2.0 KiB", "POST /x", "500"]],
    });
  });
});

describe("latencyTable", () => {
  it("lists each statistic", () => {
    const table = latencyTable(latency({ min: 0.001, mean: 0.1, p50: 0.2, p90: 0.5, p99: 1, max: 2 }));
    expect(table.name).toBe("latency");
    expect(table.title).toBe("Response time");
    expect(table.headers).toEqual(["statistic", "time"]);
    expect(table.rows).toEqual([
      ["min", "1 ms"],
      ["mean", "100 ms"],
      ["p50", "200 ms"],
      ["p90", "500 ms"],
      ["p99", "1.00 s"],
      ["max", "2.00 s"],
    ]);
  });
});

describe("errorTable", () => {
  it("lists the first problems up to the limit", () => {
    const errors = [
      { lineNumber: 3, message: "one" },
      { lineNumber: 5, message: "two" },
    ];
    expect(errorTable(errors, 1)).toEqual({
      name: "errors",
      title: "Lines that did not parse",
      headers: ["line", "problem"],
      rows: [["3", "one"]],
    });
    expect(errorTable(errors, 5).rows).toHaveLength(2);
  });
});

describe("bandwidthTable", () => {
  it("shows bytes and their share of the total", () => {
    expect(bandwidthTable([{ key: "/a", count: 1536 }, { key: "/b", count: 512 }], 2048, 1)).toEqual({
      name: "bandwidth",
      title: "Bytes sent by path",
      headers: ["key", "bytes", "share"],
      rows: [["/a", "1.5 KiB", "75.0%"]],
    });
  });
});

describe("rateTable", () => {
  it("shows requests, failures, and the failure rate", () => {
    expect(rateTable([{ key: "k", total: 4, failures: 1 }, { key: "l", total: 1, failures: 0 }], 1)).toEqual({
      name: "errorrate",
      title: "Server errors by time",
      headers: ["key", "requests", "failures", "rate"],
      rows: [["k", "4", "1", "25.0%"]],
    });
  });
});

describe("timingTable", () => {
  it("shows the mean and maximum time", () => {
    expect(timingTable([{ key: "/a", requests: 2, mean: 0.5, max: 1 }, { key: "/b", requests: 1, mean: 0, max: 0 }], 1)).toEqual({
      name: "avgtime",
      title: "Slowest paths on average",
      headers: ["key", "requests", "mean", "max"],
      rows: [["/a", "2", "500 ms", "1.00 s"]],
    });
  });
});

describe("sessionTable", () => {
  it("shows host, requests, start, and length", () => {
    const sessions = [{ host: "h", requests: 3, first: stamp(), start: 100, end: 3761 }];
    expect(sessionTable(sessions)).toEqual({
      name: "session",
      title: "Longest sessions",
      headers: ["host", "requests", "started", "length"],
      rows: [["h", "3", "2025-10-10 13:55", "1h 01m 01s"]],
    });
  });
});

describe("buildTable", () => {
  const full = summary({
    total: 4,
    bytes: 100,
    statuses: [{ key: "200", count: 4 }],
    classes: [{ key: "2xx", count: 4 }],
    methods: [{ key: "GET", count: 4 }],
    paths: [{ key: "/p", count: 4 }],
    hosts: [{ key: "h", count: 4 }],
    agents: [{ key: "Chrome", count: 4 }],
    systems: [{ key: "Linux", count: 4 }],
    buckets: [{ key: "b", count: 4 }],
    weekdays: [{ key: "Fri", count: 4 }],
    kinds: [{ key: "page", count: 4 }],
    referers: [{ key: "direct", count: 4 }],
    bandwidth: [{ key: "/p", count: 100 }],
    peaks: [{ key: "m", count: 4 }],
    rates: [{ key: "r", total: 4, failures: 0 }],
    sessions: [{ host: "h", requests: 4, first: stamp(), start: 0, end: 0 }],
    timings: [{ key: "/p", requests: 4, mean: 1, max: 1 }],
    latency: latency({ count: 4 }),
    slowest: [entry()],
    largest: [entry()],
    errors: [{ lineNumber: 1, message: "m" }],
  });

  it("builds a table for every section, from the right data", () => {
    const firstCell = (name: string) => buildTable(name, full, 5, 1).rows[0]?.[0];
    expect(firstCell("status")).toBe("200 OK");
    expect(firstCell("class")).toBe("2xx");
    expect(firstCell("method")).toBe("GET");
    expect(firstCell("path")).toBe("/p");
    expect(firstCell("host")).toBe("h");
    expect(firstCell("agent")).toBe("Chrome");
    expect(firstCell("os")).toBe("Linux");
    expect(firstCell("hour")).toBe("b");
    expect(firstCell("weekday")).toBe("Fri");
    expect(firstCell("type")).toBe("page");
    expect(firstCell("referer")).toBe("direct");
    expect(firstCell("bandwidth")).toBe("/p");
    expect(firstCell("peak")).toBe("m");
    expect(firstCell("errorrate")).toBe("r");
    expect(firstCell("session")).toBe("h");
    expect(firstCell("avgtime")).toBe("/p");
    expect(firstCell("latency")).toBe("min");
    expect(firstCell("slow")).toBe("1");
    expect(firstCell("large")).toBe("1");
    expect(firstCell("errors")).toBe("1");
  });

  it("names each table after its section and gives it a title", () => {
    for (const name of SECTIONS) {
      const table = buildTable(name, full, 5, 1);
      expect(table.name).toBe(name);
      expect(table.title).toBe(TITLES[name]);
    }
  });

  it("builds tables in the order asked", () => {
    expect(buildTables(["errors", "status"], full, 5, 1).map((t) => t.name)).toEqual(["errors", "status"]);
    expect(buildTables([], full, 5, 1)).toEqual([]);
  });

  it("passes the limit and minimum on", () => {
    const wide = summary({ total: 3, paths: [{ key: "a", count: 2 }, { key: "b", count: 1 }] });
    expect(buildTables(["path"], wide, 1, 1)[0]?.rows).toHaveLength(1);
    expect(buildTables(["path"], wide, 5, 2)[0]?.rows).toHaveLength(1);
  });
});
