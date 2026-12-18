import { LogParseError } from "./errors.js";
import { parseTimestamp } from "./timestamp.js";
import type { LineError, LogEntry } from "./types.js";

export const METHODS = [
  "GET", "HEAD", "POST", "PUT", "DELETE", "PATCH", "OPTIONS", "CONNECT", "TRACE",
];

const LINE_PATTERN =
  /^(\S+) (\S+) (\S+) \[([^\]]+)\] "([^"]*)" (\d{3}) (\d+|-) "([^"]*)" "([^"]*)" (\d+(?:\.\d+)?)$/;
const REQUEST_PATTERN = /^([A-Z]+) (\S+) (HTTP\/\d(?:\.\d)?)$/;
const IPV4_PATTERN = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/;
const HOSTNAME_PATTERN = /^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$/;

export function isIpv4(text: string): boolean {
  return IPV4_PATTERN.test(text);
}

export function parseHost(text: string): string {
  const match = IPV4_PATTERN.exec(text);
  if (match !== null) {
    for (const octet of match.slice(1)) {
      if (Number(octet) > 255) {
        throw new LogParseError(`bad address "${text}"`);
      }
    }
    return text;
  }
  if (!HOSTNAME_PATTERN.test(text)) {
    throw new LogParseError(`bad host "${text}"`);
  }
  return text.toLowerCase();
}

export function dashToEmpty(text: string): string {
  return text === "-" ? "" : text;
}

export function parseStatus(text: string): number {
  const status = Number(text);
  if (status < 100 || status > 599) {
    throw new LogParseError(`status ${status} is outside 100 to 599`);
  }
  return status;
}

export function parseBytes(text: string): number {
  if (text === "-") {
    return 0;
  }
  return Number(text);
}

export function stripQuery(path: string): string {
  const index = path.indexOf("?");
  if (index === -1) {
    return path;
  }
  return path.slice(0, index);
}

export function parseRequest(text: string): { method: string; path: string; protocol: string } {
  const match = REQUEST_PATTERN.exec(text);
  if (match === null) {
    throw new LogParseError(`bad request "${text}"`);
  }
  const method = match[1] as string;
  if (!METHODS.includes(method)) {
    throw new LogParseError(`unknown method "${method}"`);
  }
  const path = match[2] as string;
  if (!path.startsWith("/") && path !== "*") {
    throw new LogParseError(`bad path "${path}"`);
  }
  return { method, path: stripQuery(path), protocol: match[3] as string };
}

export function parseLine(line: string, lineNumber: number): LogEntry {
  const match = LINE_PATTERN.exec(line);
  if (match === null) {
    throw new LogParseError("line does not match the access-log format");
  }
  const request = parseRequest(match[5] as string);
  return {
    lineNumber,
    host: parseHost(match[1] as string),
    user: dashToEmpty(match[3] as string),
    timestamp: parseTimestamp(match[4] as string),
    method: request.method,
    path: request.path,
    protocol: request.protocol,
    status: parseStatus(match[6] as string),
    bytes: parseBytes(match[7] as string),
    referer: dashToEmpty(match[8] as string),
    agent: dashToEmpty(match[9] as string),
    seconds: Number(match[10]),
  };
}

export function isBlank(line: string): boolean {
  return line.trim() === "";
}

export function isComment(line: string): boolean {
  return line.startsWith("#");
}

export function parseLines(
  lines: string[],
  parse: (line: string, lineNumber: number) => LogEntry = parseLine,
): { entries: LogEntry[]; errors: LineError[] } {
  const entries: LogEntry[] = [];
  const errors: LineError[] = [];
  lines.forEach((line, index) => {
    if (isBlank(line) || isComment(line)) {
      return;
    }
    try {
      entries.push(parse(line, index + 1));
    } catch (error) {
      if (!(error instanceof LogParseError)) {
        throw error;
      }
      errors.push({ lineNumber: index + 1, message: error.message });
    }
  });
  return { entries, errors };
}
