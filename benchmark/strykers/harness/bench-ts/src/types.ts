export interface Timestamp {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
  second: number;
}

export interface LogEntry {
  lineNumber: number;
  host: string;
  user: string;
  timestamp: Timestamp;
  method: string;
  path: string;
  protocol: string;
  status: number;
  bytes: number;
  referer: string;
  agent: string;
  seconds: number;
}

export interface LineError {
  lineNumber: number;
  message: string;
}

export interface Filters {
  methods: string[];
  statuses: string[];
  hosts: string[];
  pathPrefix: string;
  minSeconds: number;
  noBots: boolean;
  since: Timestamp | null;
  until: Timestamp | null;
}

export interface Options {
  file: string;
  sections: string[];
  top: number;
  help: boolean;
  format: string;
  bucket: string;
  methods: string[];
  statuses: string[];
  hosts: string[];
  pathPrefix: string;
  minSeconds: number;
  normalize: boolean;
  noBots: boolean;
  depth: number;
  minCount: number;
  since: string;
  until: string;
}

export interface Count {
  key: string;
  count: number;
}

export interface Rate {
  key: string;
  total: number;
  failures: number;
}

export interface Timing {
  key: string;
  requests: number;
  mean: number;
  max: number;
}

export interface Session {
  host: string;
  requests: number;
  first: Timestamp;
  start: number;
  end: number;
}

export interface Latency {
  count: number;
  min: number;
  mean: number;
  p50: number;
  p90: number;
  p99: number;
  max: number;
}

export interface Summary {
  total: number;
  bytes: number;
  statuses: Count[];
  classes: Count[];
  methods: Count[];
  paths: Count[];
  hosts: Count[];
  agents: Count[];
  systems: Count[];
  buckets: Count[];
  kinds: Count[];
  weekdays: Count[];
  referers: Count[];
  bandwidth: Count[];
  peaks: Count[];
  rates: Rate[];
  sessions: Session[];
  timings: Timing[];
  latency: Latency;
  slowest: LogEntry[];
  largest: LogEntry[];
  errors: LineError[];
}

export interface Table {
  name: string;
  title: string;
  headers: string[];
  rows: string[][];
}
