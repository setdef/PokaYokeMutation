import { agentFamily, osFamily } from "./agent.js";
import { findSessions, longestFirst } from "./sessions.js";
import { limitDepth, kindOf, normalizePath, refererHost } from "./paths.js";
import { latencyOf, mean, sum } from "./stats.js";
import { bucketLabel, weekdayName } from "./timestamp.js";
import type { Count, LineError, LogEntry, Rate, Summary, Timing } from "./types.js";

export function countBy(entries: LogEntry[], keyOf: (entry: LogEntry) => string): Count[] {
  const counts = new Map<string, number>();
  for (const entry of entries) {
    const key = keyOf(entry);
    counts.set(key, (counts.get(key) ?? 0) + 1);
  }
  return Array.from(counts, ([key, count]) => ({ key, count }));
}

export function byCountThenKey(a: Count, b: Count): number {
  if (a.count !== b.count) {
    return b.count - a.count;
  }
  return a.key.localeCompare(b.key);
}

export function byKey(a: Count, b: Count): number {
  return a.key.localeCompare(b.key);
}

export function bySlowest(a: LogEntry, b: LogEntry): number {
  if (a.seconds !== b.seconds) {
    return b.seconds - a.seconds;
  }
  return a.lineNumber - b.lineNumber;
}

export function byLargest(a: LogEntry, b: LogEntry): number {
  if (a.bytes !== b.bytes) {
    return b.bytes - a.bytes;
  }
  return a.lineNumber - b.lineNumber;
}

export function topEntries(
  entries: LogEntry[],
  compare: (a: LogEntry, b: LogEntry) => number,
  limit: number,
): LogEntry[] {
  return [...entries].sort(compare).slice(0, limit);
}

export function statusClass(entry: LogEntry): string {
  return `${Math.floor(entry.status / 100)}xx`;
}

export function isFailure(entry: LogEntry): boolean {
  return entry.status >= 500;
}

export function sumBy(entries: LogEntry[], keyOf: (entry: LogEntry) => string): Count[] {
  const sums = new Map<string, number>();
  for (const entry of entries) {
    const key = keyOf(entry);
    sums.set(key, (sums.get(key) ?? 0) + entry.bytes);
  }
  return Array.from(sums, ([key, count]) => ({ key, count }));
}

export function rateBy(entries: LogEntry[], keyOf: (entry: LogEntry) => string): Rate[] {
  const rates = new Map<string, Rate>();
  for (const entry of entries) {
    const key = keyOf(entry);
    const rate = rates.get(key) ?? { key, total: 0, failures: 0 };
    rate.total += 1;
    rate.failures += isFailure(entry) ? 1 : 0;
    rates.set(key, rate);
  }
  return Array.from(rates.values()).sort((a, b) => a.key.localeCompare(b.key));
}

export function timingBy(entries: LogEntry[], keyOf: (entry: LogEntry) => string): Timing[] {
  const groups = new Map<string, number[]>();
  for (const entry of entries) {
    const key = keyOf(entry);
    groups.set(key, [...(groups.get(key) ?? []), entry.seconds]);
  }
  const timings = Array.from(groups, ([key, seconds]) => ({
    key,
    requests: seconds.length,
    mean: mean(seconds),
    max: Math.max(...seconds),
  }));
  return timings.sort((a, b) => (a.mean !== b.mean ? b.mean - a.mean : a.key.localeCompare(b.key)));
}

export function minuteLabel(entry: LogEntry): string {
  return bucketLabel(entry.timestamp, "minute");
}

export function pathOf(entry: LogEntry, normalize: boolean, depth: number): string {
  const path = normalize ? normalizePath(entry.path) : entry.path;
  return limitDepth(path, depth);
}

export function summarize(
  entries: LogEntry[],
  errors: LineError[],
  limit: number,
  bucket: string,
  normalize: boolean,
  depth: number,
): Summary {
  return {
    total: entries.length,
    bytes: sum(entries.map((entry) => entry.bytes)),
    statuses: countBy(entries, (entry) => String(entry.status)).sort(byKey),
    classes: countBy(entries, statusClass).sort(byKey),
    methods: countBy(entries, (entry) => entry.method).sort(byCountThenKey),
    paths: countBy(entries, (entry) => pathOf(entry, normalize, depth)).sort(byCountThenKey),
    systems: countBy(entries, (entry) => osFamily(entry.agent)).sort(byCountThenKey),
    hosts: countBy(entries, (entry) => entry.host).sort(byCountThenKey),
    agents: countBy(entries, (entry) => agentFamily(entry.agent)).sort(byCountThenKey),
    buckets: countBy(entries, (entry) => bucketLabel(entry.timestamp, bucket)).sort(byKey),
    weekdays: countBy(entries, (entry) => weekdayName(entry.timestamp)).sort(byCountThenKey),
    kinds: countBy(entries, (entry) => kindOf(entry.path)).sort(byCountThenKey),
    referers: countBy(entries, (entry) => refererHost(entry.referer)).sort(byCountThenKey),
    bandwidth: sumBy(entries, (entry) => pathOf(entry, normalize, depth)).sort(byCountThenKey),
    peaks: countBy(entries, minuteLabel).sort(byCountThenKey),
    rates: rateBy(entries, (entry) => bucketLabel(entry.timestamp, bucket)),
    timings: timingBy(entries, (entry) => pathOf(entry, normalize, depth)),
    sessions: findSessions(entries).sort(longestFirst).slice(0, limit),
    latency: latencyOf(entries.map((entry) => entry.seconds)),
    slowest: topEntries(entries, bySlowest, limit),
    largest: topEntries(entries, byLargest, limit),
    errors,
  };
}
