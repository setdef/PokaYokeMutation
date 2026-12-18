import { describe, expect, it } from "vitest";
import { UsageError } from "../src/errors.js";
import {
  DEFAULT_TOP,
  FORMATS,
  SECTIONS,
  VALUE_OPTIONS,
  applyArgument,
  applyValueOption,
  defaultOptions,
  needValue,
  parseChoice,
  parseOptions,
  parseSections,
  parseTop,
  parseWholeNumber,
  usage,
} from "../src/options.js";

describe("needValue", () => {
  it("returns a value and rejects a missing one", () => {
    expect(needValue("--top", "5")).toBe("5");
    expect(() => needValue("--top", undefined)).toThrow(new UsageError("--top needs a value"));
  });
});

describe("parseWholeNumber", () => {
  it("accepts a whole number at or above the least", () => {
    expect(parseWholeNumber("--depth", "0", 0)).toBe(0);
    expect(parseWholeNumber("--depth", "7", 0)).toBe(7);
    expect(parseWholeNumber("--top", "1", 1)).toBe(1);
  });

  it.each(["", " ", "x", "1.5", "-1", "0", "Infinity"])("rejects %j when at least 1 is needed", (text) => {
    expect(() => parseWholeNumber("--top", text, 1)).toThrow(
      new UsageError(`--top must be a whole number of at least 1, not "${text}"`),
    );
  });

  it("rejects a negative number when 0 is the least", () => {
    expect(() => parseWholeNumber("--depth", "-1", 0)).toThrow("at least 0");
  });
});

describe("parseTop", () => {
  it("reads a count of rows", () => {
    expect(parseTop("25")).toBe(25);
    expect(() => parseTop("0")).toThrow("--top must be");
  });
});

describe("parseSections", () => {
  it("reads a list of known sections", () => {
    expect(parseSections("status,slow")).toEqual(["status", "slow"]);
  });

  it("rejects an unknown section", () => {
    expect(() => parseSections("status,nope")).toThrow(
      new UsageError(`unknown section "nope"; choose from ${SECTIONS.join(", ")}`),
    );
    expect(() => parseSections("")).toThrow(UsageError);
  });

  it("knows every section", () => {
    expect(SECTIONS).toEqual([
      "status", "class", "method", "path", "host", "agent", "hour", "latency", "slow", "large", "errors",
      "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
    ]);
  });
});

describe("parseChoice", () => {
  it("accepts a choice and rejects another", () => {
    expect(parseChoice("--format", "json", FORMATS)).toBe("json");
    expect(() => parseChoice("--format", "xml", FORMATS)).toThrow(
      new UsageError('--format must be one of text, json, csv, markdown, not "xml"'),
    );
  });
});

describe("defaultOptions", () => {
  it("prints everything, ten rows, as text, by the hour", () => {
    expect(defaultOptions()).toEqual({
      file: "",
      sections: SECTIONS,
      top: 10,
      help: false,
      format: "text",
      bucket: "hour",
      methods: [],
      statuses: [],
      hosts: [],
      pathPrefix: "",
      minSeconds: 0,
      normalize: false,
      noBots: false,
      depth: 0,
      minCount: 1,
      since: "",
      until: "",
    });
    expect(DEFAULT_TOP).toBe(10);
  });
});

describe("applyValueOption", () => {
  const apply = (name: string, value: string) => {
    const options = defaultOptions();
    applyValueOption(options, name, value);
    return options;
  };

  it.each([
    [["--top", "3"], { top: 3 }],
    [["-n", "3"], { top: 3 }],
    [["--sections", "path,host"], { sections: ["path", "host"] }],
    [["-s", "path"], { sections: ["path"] }],
    [["--format", "csv"], { format: "csv" }],
    [["-f", "json"], { format: "json" }],
    [["--bucket", "day"], { bucket: "day" }],
    [["-b", "minute"], { bucket: "minute" }],
    [["--method", "get,post"], { methods: ["GET", "POST"] }],
    [["--status", "404,5xx"], { statuses: ["404", "5xx"] }],
    [["--host", "A.example"], { hosts: ["a.example"] }],
    [["--slower-than", "1.5"], { minSeconds: 1.5 }],
    [["--depth", "2"], { depth: 2 }],
    [["--min-count", "4"], { minCount: 4 }],
    [["--path-prefix", "/api"], { pathPrefix: "/api" }],
    [["--since", "2025-01-01"], { since: "2025-01-01" }],
    [["--until", "2025-02-01"], { until: "2025-02-01" }],
  ])("applies %j", ([name, value], expected) => {
    expect(apply(name as string, value as string)).toMatchObject(expected);
  });

  it("rejects an unknown name", () => {
    expect(() => applyValueOption(defaultOptions(), "--nope", "1")).toThrow(new UsageError('unknown option "--nope"'));
  });

  it("lists every option that takes a value", () => {
    for (const name of VALUE_OPTIONS) {
      expect(() => applyValueOption(defaultOptions(), name, "1")).not.toThrow(/unknown option/);
    }
    expect(VALUE_OPTIONS).toHaveLength(17);
  });
});

describe("applyArgument", () => {
  it("sets a flag and uses one argument", () => {
    const options = defaultOptions();
    expect(applyArgument(options, ["--help"], 0)).toBe(1);
    expect(options.help).toBe(true);
    expect(applyArgument(options, ["-h"], 0)).toBe(1);
    expect(applyArgument(options, ["--no-bots"], 0)).toBe(1);
    expect(options.noBots).toBe(true);
    expect(applyArgument(options, ["--normalize"], 0)).toBe(1);
    expect(options.normalize).toBe(true);
  });

  it("takes a value and uses two arguments", () => {
    const options = defaultOptions();
    expect(applyArgument(options, ["x", "--top", "4"], 1)).toBe(2);
    expect(options.top).toBe(4);
  });

  it("rejects an option with no value", () => {
    expect(() => applyArgument(defaultOptions(), ["--top"], 0)).toThrow(new UsageError("--top needs a value"));
  });

  it("takes the file name", () => {
    const options = defaultOptions();
    expect(applyArgument(options, ["a.log"], 0)).toBe(1);
    expect(options.file).toBe("a.log");
  });

  it("rejects a second file and an unknown option", () => {
    const options = { ...defaultOptions(), file: "a.log" };
    expect(() => applyArgument(options, ["b.log"], 0)).toThrow(new UsageError("only one file may be given"));
    expect(() => applyArgument(defaultOptions(), ["-x"], 0)).toThrow(new UsageError('unknown option "-x"'));
  });
});

describe("parseOptions", () => {
  it("reads a file name alone", () => {
    expect(parseOptions(["a.log"])).toEqual({ ...defaultOptions(), file: "a.log" });
  });

  it("reads options before and after the file name", () => {
    const options = parseOptions(["-n", "3", "a.log", "--format", "json", "--no-bots"]);
    expect(options).toMatchObject({ file: "a.log", top: 3, format: "json", noBots: true });
  });

  it("lets the help flag stand alone", () => {
    expect(parseOptions(["--help"]).help).toBe(true);
  });

  it("rejects a missing file name", () => {
    expect(() => parseOptions([])).toThrow(new UsageError("no file given"));
    expect(() => parseOptions(["-n", "3"])).toThrow(new UsageError("no file given"));
  });

  it("passes on the error of an option", () => {
    expect(() => parseOptions(["a.log", "--top", "x"])).toThrow(UsageError);
    expect(() => parseOptions(["a.log", "--bogus"])).toThrow('unknown option "--bogus"');
  });
});

describe("usage", () => {
  it("describes every option", () => {
    const text = usage();
    expect(text.startsWith("Usage: logsum [options] FILE\n\nOptions:\n")).toBe(true);
    for (const flag of [
      "--sections", "--top", "--format", "--bucket", "--method", "--status", "--host",
      "--slower-than", "--depth", "--min-count", "--no-bots", "--normalize", "--path-prefix",
      "--since", "--until", "--help",
    ]) {
      expect(text).toContain(flag);
    }
    expect(text).toContain(SECTIONS.join(", "));
    expect(text).toContain("(default: 10)");
  });
});
