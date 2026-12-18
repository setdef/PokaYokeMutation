import { bar, formatBytes, formatDuration, formatPercent, formatSeconds } from "./format.js";
import { describeStatus } from "./status-text.js";
import { bucketLabel } from "./timestamp.js";
import type { Count, LineError, Latency, LogEntry, Rate, Session, Summary, Table, Timing } from "./types.js";

export const TITLES: Record<string, string> = {
  status: "Requests by status",
  class: "Requests by status class",
  method: "Requests by method",
  path: "Requests by path",
  host: "Requests by host",
  agent: "Requests by user agent",
  os: "Requests by operating system",
  weekday: "Requests by day of the week",
  avgtime: "Slowest paths on average",
  hour: "Requests by time",
  latency: "Response time",
  slow: "Slowest requests",
  large: "Largest responses",
  errors: "Lines that did not parse",
  type: "Requests by kind of file",
  referer: "Requests by referer",
  bandwidth: "Bytes sent by path",
  peak: "Busiest minutes",
  errorrate: "Server errors by time",
  session: "Longest sessions",
};

export function countTable(
  name: string,
  counts: Count[],
  total: number,
  limit: number,
  minCount: number,
): Table {
  const shown = counts.filter((item) => item.count >= minCount).slice(0, limit);
  const most = Math.max(0, ...shown.map((item) => item.count));
  const rows = shown.map((item) => [
    item.key,
    String(item.count),
    formatPercent(item.count, total),
    bar(item.count, most, 20),
  ]);
  return { name, title: TITLES[name] as string, headers: ["key", "requests", "share", "chart"], rows };
}

export function requestText(entry: LogEntry): string {
  return `${entry.method} ${entry.path}`;
}

export function slowTable(entries: LogEntry[]): Table {
  const rows = entries.map((entry) => [
    String(entry.lineNumber),
    formatSeconds(entry.seconds),
    requestText(entry),
    String(entry.status),
  ]);
  return { name: "slow", title: TITLES["slow"] as string, headers: ["line", "time", "request", "status"], rows };
}

export function largeTable(entries: LogEntry[]): Table {
  const rows = entries.map((entry) => [
    String(entry.lineNumber),
    formatBytes(entry.bytes),
    requestText(entry),
    String(entry.status),
  ]);
  return { name: "large", title: TITLES["large"] as string, headers: ["line", "size", "request", "status"], rows };
}

export function latencyTable(latency: Latency): Table {
  const rows = [
    ["min", formatSeconds(latency.min)],
    ["mean", formatSeconds(latency.mean)],
    ["p50", formatSeconds(latency.p50)],
    ["p90", formatSeconds(latency.p90)],
    ["p99", formatSeconds(latency.p99)],
    ["max", formatSeconds(latency.max)],
  ];
  return { name: "latency", title: TITLES["latency"] as string, headers: ["statistic", "time"], rows };
}

export function errorTable(errors: LineError[], limit: number): Table {
  const rows = errors.slice(0, limit).map((error) => [String(error.lineNumber), error.message]);
  return { name: "errors", title: TITLES["errors"] as string, headers: ["line", "problem"], rows };
}

export function bandwidthTable(counts: Count[], bytes: number, limit: number): Table {
  const rows = counts
    .slice(0, limit)
    .map((item) => [item.key, formatBytes(item.count), formatPercent(item.count, bytes)]);
  return { name: "bandwidth", title: TITLES["bandwidth"] as string, headers: ["key", "bytes", "share"], rows };
}

export function rateTable(rates: Rate[], limit: number): Table {
  const rows = rates
    .slice(0, limit)
    .map((rate) => [rate.key, String(rate.total), String(rate.failures), formatPercent(rate.failures, rate.total)]);
  return { name: "errorrate", title: TITLES["errorrate"] as string, headers: ["key", "requests", "failures", "rate"], rows };
}

export function sessionTable(sessions: Session[]): Table {
  const rows = sessions.map((session) => [
    session.host,
    String(session.requests),
    bucketLabel(session.first, "minute"),
    formatDuration(session.end - session.start),
  ]);
  return { name: "session", title: TITLES["session"] as string, headers: ["host", "requests", "started", "length"], rows };
}

export function statusTable(counts: Count[], total: number, limit: number, minCount: number): Table {
  const table = countTable("status", counts, total, limit, minCount);
  table.rows.forEach((row) => {
    row[0] = describeStatus(row[0] as string);
  });
  return table;
}

export function timingTable(timings: Timing[], limit: number): Table {
  const rows = timings
    .slice(0, limit)
    .map((timing) => [timing.key, String(timing.requests), formatSeconds(timing.mean), formatSeconds(timing.max)]);
  return { name: "avgtime", title: TITLES["avgtime"] as string, headers: ["key", "requests", "mean", "max"], rows };
}

export function buildTable(name: string, summary: Summary, limit: number, minCount: number): Table {
  switch (name) {
    case "status":
      return statusTable(summary.statuses, summary.total, limit, minCount);
    case "class":
      return countTable(name, summary.classes, summary.total, limit, minCount);
    case "method":
      return countTable(name, summary.methods, summary.total, limit, minCount);
    case "path":
      return countTable(name, summary.paths, summary.total, limit, minCount);
    case "host":
      return countTable(name, summary.hosts, summary.total, limit, minCount);
    case "agent":
      return countTable(name, summary.agents, summary.total, limit, minCount);
    case "hour":
      return countTable(name, summary.buckets, summary.total, limit, minCount);
    case "os":
      return countTable(name, summary.systems, summary.total, limit, minCount);
    case "weekday":
      return countTable(name, summary.weekdays, summary.total, limit, minCount);
    case "avgtime":
      return timingTable(summary.timings, limit);
    case "latency":
      return latencyTable(summary.latency);
    case "slow":
      return slowTable(summary.slowest);
    case "large":
      return largeTable(summary.largest);
    case "type":
      return countTable(name, summary.kinds, summary.total, limit, minCount);
    case "referer":
      return countTable(name, summary.referers, summary.total, limit, minCount);
    case "bandwidth":
      return bandwidthTable(summary.bandwidth, summary.bytes, limit);
    case "peak":
      return countTable(name, summary.peaks, summary.total, limit, minCount);
    case "session":
      return sessionTable(summary.sessions);
    case "errorrate":
      return rateTable(summary.rates, limit);
    default:
      return errorTable(summary.errors, limit);
  }
}

export function buildTables(
  sections: string[],
  summary: Summary,
  limit: number,
  minCount: number,
): Table[] {
  return sections.map((name) => buildTable(name, summary, limit, minCount));
}
