import { agentFamily } from "./agent.js";
import { UsageError } from "./errors.js";
import { compareTimestamps, parseBoundary } from "./timestamp.js";
import type { Filters, LogEntry, Options } from "./types.js";

const STATUS_PATTERN = /^[1-5](\d{2}|xx)$/;

export function checkStatusPattern(pattern: string): string {
  if (!STATUS_PATTERN.test(pattern)) {
    throw new UsageError(`bad status "${pattern}"; write 404 or 4xx`);
  }
  return pattern;
}

export function parseStatusList(text: string): string[] {
  return text.split(",").map(checkStatusPattern);
}

export function parseMethodList(text: string): string[] {
  return text.split(",").map((name) => name.toUpperCase());
}

export function parseHostList(text: string): string[] {
  return text.split(",").map((name) => name.toLowerCase());
}

export function parseMinSeconds(text: string): number {
  const seconds = Number(text);
  if (text.trim() === "" || !Number.isFinite(seconds) || seconds < 0) {
    throw new UsageError(`--slower-than must be a number of seconds, not "${text}"`);
  }
  return seconds;
}

export function matchesStatus(status: number, patterns: string[]): boolean {
  if (patterns.length === 0) {
    return true;
  }
  const text = String(status);
  return patterns.some((pattern) => {
    if (pattern.endsWith("xx")) {
      return text[0] === pattern[0];
    }
    return text === pattern;
  });
}

export function matchesMethod(method: string, methods: string[]): boolean {
  return methods.length === 0 || methods.includes(method);
}

export function matchesHost(host: string, hosts: string[]): boolean {
  return hosts.length === 0 || hosts.includes(host);
}

export function matchesSpeed(seconds: number, minSeconds: number): boolean {
  return seconds >= minSeconds;
}

export function matchesAgent(agent: string, noBots: boolean): boolean {
  return !noBots || agentFamily(agent) !== "bot";
}

export function matchesPath(path: string, prefix: string): boolean {
  return path.startsWith(prefix);
}

export function matchesRange(entry: LogEntry, filters: Filters): boolean {
  if (filters.since !== null && compareTimestamps(entry.timestamp, filters.since) < 0) {
    return false;
  }
  if (filters.until !== null && compareTimestamps(entry.timestamp, filters.until) >= 0) {
    return false;
  }
  return true;
}

export function buildFilters(options: Options): Filters {
  return {
    methods: options.methods,
    statuses: options.statuses,
    hosts: options.hosts,
    pathPrefix: options.pathPrefix,
    minSeconds: options.minSeconds,
    noBots: options.noBots,
    since: options.since === "" ? null : parseBoundary(options.since),
    until: options.until === "" ? null : parseBoundary(options.until),
  };
}

export function matches(entry: LogEntry, filters: Filters): boolean {
  return (
    matchesMethod(entry.method, filters.methods) &&
    matchesStatus(entry.status, filters.statuses) &&
    matchesHost(entry.host, filters.hosts) &&
    matchesPath(entry.path, filters.pathPrefix) &&
    matchesSpeed(entry.seconds, filters.minSeconds) &&
    matchesAgent(entry.agent, filters.noBots) &&
    matchesRange(entry, filters)
  );
}

export function applyFilters(entries: LogEntry[], filters: Filters): LogEntry[] {
  return entries.filter((entry) => matches(entry, filters));
}
