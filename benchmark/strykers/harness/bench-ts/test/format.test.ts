import { describe, expect, it } from "vitest";
import {
  bar,
  csvField,
  formatBytes,
  formatDuration,
  formatPercent,
  formatSeconds,
  markdownCell,
  padLeft,
  padRight,
} from "../src/format.js";

describe("formatBytes", () => {
  it("uses the largest unit below 1024 of the next", () => {
    expect(formatBytes(0)).toBe("0 B");
    expect(formatBytes(1023)).toBe("1023 B");
    expect(formatBytes(1024)).toBe("1.0 KiB");
    expect(formatBytes(1536)).toBe("1.5 KiB");
    expect(formatBytes(1024 * 1024 - 1)).toBe("1024.0 KiB");
    expect(formatBytes(1024 * 1024)).toBe("1.0 MiB");
    expect(formatBytes(5 * 1024 * 1024)).toBe("5.0 MiB");
    expect(formatBytes(1024 * 1024 * 1024 - 1)).toBe("1024.0 MiB");
    expect(formatBytes(1024 * 1024 * 1024)).toBe("1.0 GiB");
    expect(formatBytes(3 * 1024 * 1024 * 1024)).toBe("3.0 GiB");
  });
});

describe("formatPercent", () => {
  it("gives one decimal", () => {
    expect(formatPercent(1, 3)).toBe("33.3%");
    expect(formatPercent(1, 1)).toBe("100.0%");
    expect(formatPercent(0, 5)).toBe("0.0%");
  });

  it("gives 0.0% of nothing", () => {
    expect(formatPercent(0, 0)).toBe("0.0%");
  });
});

describe("formatSeconds", () => {
  it("uses milliseconds below one second", () => {
    expect(formatSeconds(0)).toBe("0 ms");
    expect(formatSeconds(0.1234)).toBe("123 ms");
    expect(formatSeconds(0.9996)).toBe("1000 ms");
  });

  it("uses seconds from one second", () => {
    expect(formatSeconds(1)).toBe("1.00 s");
    expect(formatSeconds(12.5)).toBe("12.50 s");
    expect(formatSeconds(2.5)).toBe("2.50 s");
  });
});

describe("formatDuration", () => {
  it("shows seconds, minutes, or hours as needed", () => {
    expect(formatDuration(0)).toBe("0s");
    expect(formatDuration(59)).toBe("59s");
    expect(formatDuration(60)).toBe("1m 00s");
    expect(formatDuration(125)).toBe("2m 05s");
    expect(formatDuration(3599)).toBe("59m 59s");
    expect(formatDuration(3600)).toBe("1h 00m 00s");
    expect(formatDuration(3661)).toBe("1h 01m 01s");
    expect(formatDuration(36000 + 59 * 60 + 59)).toBe("10h 59m 59s");
  });
});

describe("bar", () => {
  it("scales a count to a width", () => {
    expect(bar(5, 10, 20)).toBe("#".repeat(10));
    expect(bar(10, 10, 20)).toBe("#".repeat(20));
    expect(bar(0, 10, 20)).toBe("");
    expect(bar(1, 3, 20)).toBe("#######");
  });

  it("is empty when the most is 0", () => {
    expect(bar(0, 0, 20)).toBe("");
  });
});

describe("padding", () => {
  it("pads on the left and on the right", () => {
    expect(padLeft("ab", 4)).toBe("  ab");
    expect(padRight("ab", 4)).toBe("ab  ");
    expect(padLeft("abcd", 2)).toBe("abcd");
  });
});

describe("csvField", () => {
  it("quotes a field only when it needs it", () => {
    expect(csvField("plain")).toBe("plain");
    expect(csvField("a,b")).toBe('"a,b"');
    expect(csvField('say "hi"')).toBe('"say ""hi"""');
    expect(csvField("a\nb")).toBe('"a\nb"');
    expect(csvField("")).toBe("");
  });
});

describe("markdownCell", () => {
  it("escapes the pipe", () => {
    expect(markdownCell("a|b|c")).toBe("a\\|b\\|c");
    expect(markdownCell("plain")).toBe("plain");
  });
});
