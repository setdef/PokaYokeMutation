import { describe, expect, it } from "vitest";
import { LogParseError } from "../src/errors.js";
import {
  METHODS,
  dashToEmpty,
  isBlank,
  isComment,
  isIpv4,
  parseBytes,
  parseHost,
  parseLine,
  parseLines,
  parseRequest,
  parseStatus,
  stripQuery,
} from "../src/parser.js";
import { logLine, stamp } from "./support.js";

describe("isIpv4", () => {
  it("recognizes four dotted numbers", () => {
    expect(isIpv4("10.0.0.1")).toBe(true);
    expect(isIpv4("10.0.0")).toBe(false);
    expect(isIpv4("example.com")).toBe(false);
  });
});

describe("parseHost", () => {
  it("returns an IPv4 address unchanged", () => {
    expect(parseHost("203.0.113.5")).toBe("203.0.113.5");
    expect(parseHost("255.255.255.255")).toBe("255.255.255.255");
  });

  it.each(["256.0.0.1", "1.256.0.1", "1.1.256.1", "1.1.1.256"])("rejects the address %s", (text) => {
    expect(() => parseHost(text)).toThrow(new LogParseError(`bad address "${text}"`));
  });

  it("lowercases a host name", () => {
    expect(parseHost("Web-1.Example.COM")).toBe("web-1.example.com");
    expect(parseHost("a")).toBe("a");
  });

  it.each(["-bad", "bad-", "ba_d", "ba d", ".x", "x."])("rejects the host %j", (text) => {
    expect(() => parseHost(text)).toThrow(new LogParseError(`bad host "${text}"`));
  });
});

describe("dashToEmpty", () => {
  it("turns a lone dash into an empty string", () => {
    expect(dashToEmpty("-")).toBe("");
    expect(dashToEmpty("alice")).toBe("alice");
    expect(dashToEmpty("--")).toBe("--");
  });
});

describe("parseStatus", () => {
  it("accepts 100 through 599", () => {
    expect(parseStatus("100")).toBe(100);
    expect(parseStatus("404")).toBe(404);
    expect(parseStatus("599")).toBe(599);
  });

  it("rejects 099 and 600", () => {
    expect(() => parseStatus("099")).toThrow(new LogParseError("status 99 is outside 100 to 599"));
    expect(() => parseStatus("600")).toThrow(new LogParseError("status 600 is outside 100 to 599"));
  });
});

describe("parseBytes", () => {
  it("reads a count and treats a dash as zero", () => {
    expect(parseBytes("2326")).toBe(2326);
    expect(parseBytes("0")).toBe(0);
    expect(parseBytes("-")).toBe(0);
  });
});

describe("stripQuery", () => {
  it("cuts the path at the question mark", () => {
    expect(stripQuery("/a?b=1")).toBe("/a");
    expect(stripQuery("/a")).toBe("/a");
    expect(stripQuery("/?x")).toBe("/");
  });
});

describe("parseRequest", () => {
  it("splits method, path, and protocol", () => {
    expect(parseRequest("GET /a/b?c=1 HTTP/1.1")).toEqual({ method: "GET", path: "/a/b", protocol: "HTTP/1.1" });
    expect(parseRequest("OPTIONS * HTTP/2")).toEqual({ method: "OPTIONS", path: "*", protocol: "HTTP/2" });
  });

  it("accepts every known method", () => {
    for (const method of METHODS) {
      expect(parseRequest(`${method} / HTTP/1.0`).method).toBe(method);
    }
  });

  it("rejects text that is not a request", () => {
    expect(() => parseRequest("-")).toThrow(new LogParseError('bad request "-"'));
    expect(() => parseRequest("get / HTTP/1.1")).toThrow(LogParseError);
    expect(() => parseRequest("GET / HTTP/1.1 extra")).toThrow(LogParseError);
  });

  it("rejects an unknown method", () => {
    expect(() => parseRequest("BREW / HTTP/1.1")).toThrow(new LogParseError('unknown method "BREW"'));
  });

  it("rejects a path that does not start with a slash", () => {
    expect(() => parseRequest("GET index.html HTTP/1.1")).toThrow(new LogParseError('bad path "index.html"'));
  });
});

describe("parseLine", () => {
  it("parses a whole line", () => {
    expect(parseLine(logLine(), 7)).toEqual({
      lineNumber: 7,
      host: "203.0.113.5",
      user: "alice",
      timestamp: stamp(),
      method: "GET",
      path: "/index.html",
      protocol: "HTTP/1.1",
      status: 200,
      bytes: 2326,
      referer: "https://Example.com/start",
      agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
      seconds: 0.123,
    });
  });

  it("turns dashes into empty fields", () => {
    const parsed = parseLine(logLine({ user: "-", bytes: "-", referer: "-", agent: "-" }), 1);
    expect(parsed).toMatchObject({ user: "", bytes: 0, referer: "", agent: "" });
  });

  it("reads a whole number of seconds", () => {
    expect(parseLine(logLine({ seconds: "2" }), 1).seconds).toBe(2);
  });

  it("rejects a line in another format", () => {
    expect(() => parseLine("hello", 1)).toThrow(new LogParseError("line does not match the access-log format"));
    expect(() => parseLine(logLine({ seconds: "fast" }), 1)).toThrow(LogParseError);
    expect(() => parseLine(logLine({ status: "20" }), 1)).toThrow(LogParseError);
    expect(() => parseLine(logLine() + " extra", 1)).toThrow(LogParseError);
  });

  it("passes on the error of a field", () => {
    expect(() => parseLine(logLine({ host: "300.1.1.1" }), 1)).toThrow('bad address "300.1.1.1"');
    expect(() => parseLine(logLine({ time: "10/Foo/2025:13:55:36 +0000" }), 1)).toThrow("unknown month");
    expect(() => parseLine(logLine({ request: "BREW / HTTP/1.1" }), 1)).toThrow("unknown method");
    expect(() => parseLine(logLine({ status: "999" }), 1)).toThrow("status 999");
  });
});

describe("isBlank and isComment", () => {
  it("finds blank lines", () => {
    expect(isBlank("")).toBe(true);
    expect(isBlank("  \t")).toBe(true);
    expect(isBlank(" x ")).toBe(false);
  });

  it("finds comment lines", () => {
    expect(isComment("# note")).toBe(true);
    expect(isComment(" # note")).toBe(false);
  });
});

describe("parseLines", () => {
  it("collects entries and errors, numbering lines from 1", () => {
    const result = parseLines([logLine(), "", "# comment", "garbage", logLine({ status: "404" })]);
    expect(result.entries.map((e) => [e.lineNumber, e.status])).toEqual([
      [1, 200],
      [5, 404],
    ]);
    expect(result.errors).toEqual([{ lineNumber: 4, message: "line does not match the access-log format" }]);
  });

  it("passes on an error that is not a parse error", () => {
    const parse = () => {
      throw new TypeError("boom");
    };
    expect(() => parseLines([logLine()], parse)).toThrow("boom");
  });

  it("returns nothing for no lines", () => {
    expect(parseLines([])).toEqual({ entries: [], errors: [] });
  });
});
