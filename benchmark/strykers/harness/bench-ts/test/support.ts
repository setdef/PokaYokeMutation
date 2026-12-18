import type { Latency, LogEntry, Options, Summary, Timestamp } from "../src/types.js";
import { defaultOptions } from "../src/options.js";

export function stamp(overrides: Partial<Timestamp> = {}): Timestamp {
  return { year: 2025, month: 10, day: 10, hour: 13, minute: 55, second: 36, ...overrides };
}

export function entry(overrides: Partial<LogEntry> = {}): LogEntry {
  return {
    lineNumber: 1,
    host: "203.0.113.5",
    user: "",
    timestamp: stamp(),
    method: "GET",
    path: "/index.html",
    protocol: "HTTP/1.1",
    status: 200,
    bytes: 1000,
    referer: "",
    agent: "",
    seconds: 0.1,
    ...overrides,
  };
}

export interface LineParts {
  host: string;
  ident: string;
  user: string;
  time: string;
  request: string;
  status: string;
  bytes: string;
  referer: string;
  agent: string;
  seconds: string;
}

export function logLine(overrides: Partial<LineParts> = {}): string {
  const parts: LineParts = {
    host: "203.0.113.5",
    ident: "-",
    user: "alice",
    time: "10/Oct/2025:13:55:36 +0000",
    request: "GET /index.html?x=1 HTTP/1.1",
    status: "200",
    bytes: "2326",
    referer: "https://Example.com/start",
    agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
    seconds: "0.123",
    ...overrides,
  };
  return `${parts.host} ${parts.ident} ${parts.user} [${parts.time}] "${parts.request}" ${parts.status} ${parts.bytes} "${parts.referer}" "${parts.agent}" ${parts.seconds}`;
}

export function options(overrides: Partial<Options> = {}): Options {
  return { ...defaultOptions(), file: "access.log", ...overrides };
}

export function latency(overrides: Partial<Latency> = {}): Latency {
  return { count: 0, min: 0, mean: 0, p50: 0, p90: 0, p99: 0, max: 0, ...overrides };
}

export function summary(overrides: Partial<Summary> = {}): Summary {
  return {
    total: 0,
    bytes: 0,
    statuses: [],
    classes: [],
    methods: [],
    paths: [],
    hosts: [],
    agents: [],
    systems: [],
    buckets: [],
    weekdays: [],
    kinds: [],
    referers: [],
    bandwidth: [],
    peaks: [],
    rates: [],
    sessions: [],
    timings: [],
    latency: latency(),
    slowest: [],
    largest: [],
    errors: [],
    ...overrides,
  };
}
