import { describe, expect, it, vi } from "vitest";
import { isFileError, realStreams, run, splitLines, summaryOf } from "../src/cli.js";
import type { Streams } from "../src/cli.js";
import { usage } from "../src/options.js";
import { logLine, options } from "./support.js";

interface Fake {
  streams: Streams;
  out: string[];
  err: string[];
  read: string[];
}

function fake(files: Record<string, string>): Fake {
  const out: string[] = [];
  const err: string[] = [];
  const read: string[] = [];
  const streams: Streams = {
    readFile: (path) => {
      read.push(path);
      const text = files[path];
      if (text === undefined) {
        throw Object.assign(new Error(`ENOENT: no such file, open '${path}'`), { code: "ENOENT" });
      }
      return text;
    },
    out: (text) => out.push(text),
    err: (text) => err.push(text),
  };
  return { streams, out, err, read };
}

const log = [
  logLine({ request: "GET /a HTTP/1.1", status: "200", seconds: "0.5" }),
  logLine({ request: "GET /b HTTP/1.1", status: "500", seconds: "2" }),
  logLine({ request: "POST /a HTTP/1.1", status: "404", seconds: "1" }),
].join("\n") + "\n";

describe("splitLines", () => {
  it("splits on newlines and drops the last empty piece", () => {
    expect(splitLines("a\nb\n")).toEqual(["a", "b"]);
    expect(splitLines("a\nb")).toEqual(["a", "b"]);
    expect(splitLines("")).toEqual([]);
  });

  it("keeps blank lines in the middle and strips carriage returns", () => {
    expect(splitLines("a\r\n\r\nb\r\n")).toEqual(["a", "", "b"]);
    expect(splitLines("a\rb")).toEqual(["a\rb"]);
  });
});

describe("isFileError", () => {
  it("is true for an error with a code", () => {
    expect(isFileError(Object.assign(new Error("x"), { code: "EACCES" }))).toBe(true);
    expect(isFileError(new Error("x"))).toBe(false);
    expect(isFileError("x")).toBe(false);
    expect(isFileError({ code: "x" })).toBe(false);
  });
});

describe("summaryOf", () => {
  it("parses, filters, and summarizes", () => {
    const result = summaryOf(log, options({ statuses: ["5xx", "4xx"], top: 1 }));
    expect(result.total).toBe(2);
    expect(result.slowest).toHaveLength(1);
  });

  it("keeps the lines that did not parse", () => {
    const result = summaryOf(log + "garbage\n", options());
    expect(result.errors).toEqual([{ lineNumber: 4, message: "line does not match the access-log format" }]);
  });

  it("buckets, normalizes, and limits depth as asked", () => {
    const result = summaryOf(log, options({ bucket: "month", normalize: true, depth: 1 }));
    expect(result.buckets).toEqual([{ key: "2025-10", count: 3 }]);
    expect(result.paths).toEqual([{ key: "/a", count: 2 }, { key: "/b", count: 1 }]);
  });
});

describe("run", () => {
  it("prints help and exits 0 without reading a file", () => {
    const f = fake({});
    expect(run(["--help"], f.streams)).toBe(0);
    expect(f.out).toEqual([usage() + "\n"]);
    expect(f.read).toEqual([]);
    expect(f.err).toEqual([]);
  });

  it("prints a text report and exits 0", () => {
    const f = fake({ "a.log": log });
    expect(run(["--sections", "status,slow", "--top", "2", "a.log"], f.streams)).toBe(0);
    expect(f.read).toEqual(["a.log"]);
    expect(f.err).toEqual([]);
    expect(f.out).toHaveLength(1);
    expect(f.out[0]).toBe(
      [
        "Requests: 3",
        "Bytes sent: 6.8 KiB",
        "Unparsed lines: 0",
        "",
        "Requests by status",
        "------------------",
        "key            requests  share                 chart",
        "200 OK                1  33.3%  ####################",
        "404 Not Found         1  33.3%  ####################",
        "",
        "Slowest requests",
        "----------------",
        "line    time  request  status",
        "2     2.00 s   GET /b     500",
        "3     1.00 s  POST /a     404",
        "",
      ].join("\n"),
    );
  });

  it("prints json and csv and markdown", () => {
    const json = fake({ "a.log": log });
    expect(run(["-f", "json", "-s", "method", "a.log"], json.streams)).toBe(0);
    expect(JSON.parse(json.out[0] as string).sections.method).toEqual([
      { key: "GET", requests: "2", share: "66.7%", chart: "####################" },
      { key: "POST", requests: "1", share: "33.3%", chart: "##########" },
    ]);
    const csv = fake({ "a.log": log });
    expect(run(["-f", "csv", "-s", "class", "a.log"], csv.streams)).toBe(0);
    expect(csv.out[0]).toContain("class,2xx,1,33.3%");
    const markdown = fake({ "a.log": log });
    expect(run(["-f", "markdown", "-s", "class", "a.log"], markdown.streams)).toBe(0);
    expect(markdown.out[0]).toContain("## Requests by status class");
  });

  it("exits 1 when some lines did not parse, and still prints the report", () => {
    const f = fake({ "a.log": log + "garbage\n" });
    expect(run(["-s", "errors", "a.log"], f.streams)).toBe(1);
    expect(f.out[0]).toContain("Unparsed lines: 1");
    expect(f.out[0]).toMatch(/4 +line does not match the access-log format/);
    expect(f.err).toEqual([]);
  });

  it("exits 2 with the usage on a usage error", () => {
    const f = fake({});
    expect(run(["--top"], f.streams)).toBe(2);
    expect(f.out).toEqual([]);
    expect(f.err).toEqual([`logsum: --top needs a value\n${usage()}\n`]);
  });

  it("exits 2 on a bad time", () => {
    const f = fake({ "a.log": log });
    expect(run(["--since", "soon", "a.log"], f.streams)).toBe(2);
    expect(f.err[0]).toContain('bad time "soon"');
  });

  it("exits 2 when the file cannot be read", () => {
    const f = fake({});
    expect(run(["missing.log"], f.streams)).toBe(2);
    expect(f.err).toEqual(["logsum: cannot read file: ENOENT: no such file, open 'missing.log'\n"]);
  });

  it("passes on any other error", () => {
    const streams = fake({}).streams;
    streams.readFile = () => {
      throw new TypeError("boom");
    };
    expect(() => run(["a.log"], streams)).toThrow("boom");
  });
});

describe("realStreams", () => {
  it("reads files and writes to the process streams", () => {
    const streams = realStreams();
    const stdout = vi.spyOn(process.stdout, "write").mockImplementation(() => true);
    const stderr = vi.spyOn(process.stderr, "write").mockImplementation(() => true);
    streams.out("to out");
    streams.err("to err");
    expect(stdout).toHaveBeenCalledWith("to out");
    expect(stderr).toHaveBeenCalledWith("to err");
    stdout.mockRestore();
    stderr.mockRestore();
    expect(streams.readFile(new URL("./support.ts", import.meta.url).pathname)).toContain("export function logLine");
    expect(() => streams.readFile("/no/such/file")).toThrow(/ENOENT/);
  });
});
