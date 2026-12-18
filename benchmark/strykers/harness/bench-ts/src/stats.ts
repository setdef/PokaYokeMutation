import type { Latency } from "./types.js";

export function sum(values: number[]): number {
  return values.reduce((total, value) => total + value, 0);
}

export function mean(values: number[]): number {
  if (values.length === 0) {
    return 0;
  }
  return sum(values) / values.length;
}

export function sortedCopy(values: number[]): number[] {
  return [...values].sort((a, b) => a - b);
}

export function percentile(sorted: number[], percent: number): number {
  if (sorted.length === 0) {
    return 0;
  }
  const rank = Math.ceil((percent / 100) * sorted.length);
  const index = Math.max(rank, 1) - 1;
  return sorted[index] as number;
}

export function latencyOf(values: number[]): Latency {
  const sorted = sortedCopy(values);
  return {
    count: sorted.length,
    min: percentile(sorted, 0),
    mean: mean(sorted),
    p50: percentile(sorted, 50),
    p90: percentile(sorted, 90),
    p99: percentile(sorted, 99),
    max: percentile(sorted, 100),
  };
}
