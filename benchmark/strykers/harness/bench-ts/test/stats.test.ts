import { describe, expect, it } from "vitest";
import { latencyOf, mean, percentile, sortedCopy, sum } from "../src/stats.js";

describe("sum", () => {
  it("adds numbers", () => {
    expect(sum([1, 2, 3.5])).toBe(6.5);
    expect(sum([])).toBe(0);
  });
});

describe("mean", () => {
  it("averages numbers", () => {
    expect(mean([1, 2, 6])).toBe(3);
  });

  it("returns 0 for no numbers", () => {
    expect(mean([])).toBe(0);
  });
});

describe("sortedCopy", () => {
  it("sorts numerically without changing the original", () => {
    const values = [10, 9, 100, 1];
    expect(sortedCopy(values)).toEqual([1, 9, 10, 100]);
    expect(values).toEqual([10, 9, 100, 1]);
  });
});

describe("percentile", () => {
  const sorted = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

  it("uses the nearest rank", () => {
    expect(percentile(sorted, 50)).toBe(5);
    expect(percentile(sorted, 90)).toBe(9);
    expect(percentile(sorted, 99)).toBe(10);
    expect(percentile(sorted, 100)).toBe(10);
    expect(percentile(sorted, 10)).toBe(1);
    expect(percentile(sorted, 11)).toBe(2);
  });

  it("returns the first value for 0", () => {
    expect(percentile(sorted, 0)).toBe(1);
  });

  it("returns 0 for no values", () => {
    expect(percentile([], 50)).toBe(0);
  });
});

describe("latencyOf", () => {
  it("describes a set of times", () => {
    expect(latencyOf([0.4, 0.1, 0.2, 0.3])).toEqual({
      count: 4,
      min: 0.1,
      mean: 0.25,
      p50: 0.2,
      p90: 0.4,
      p99: 0.4,
      max: 0.4,
    });
  });

  it("describes no times as zeros", () => {
    expect(latencyOf([])).toEqual({ count: 0, min: 0, mean: 0, p50: 0, p90: 0, p99: 0, max: 0 });
  });
});
