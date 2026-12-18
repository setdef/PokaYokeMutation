import { LogParseError, UsageError } from "./errors.js";
import type { Timestamp } from "./types.js";

export const MONTHS = [
  "Jan", "Feb", "Mar", "Apr", "May", "Jun",
  "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

export const MIN_YEAR = 1970;

export const BUCKETS = ["minute", "hour", "day", "month"];

const LOG_PATTERN = /^(\d{2})\/([A-Za-z]{3})\/(\d{4}):(\d{2}):(\d{2}):(\d{2}) ([+-]\d{4})$/;
const BOUNDARY_PATTERN = /^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2}))?)?$/;

export function monthNumber(name: string): number {
  const index = MONTHS.indexOf(name);
  if (index === -1) {
    throw new LogParseError(`unknown month "${name}"`);
  }
  return index + 1;
}

export function isLeapYear(year: number): boolean {
  if (year % 400 === 0) {
    return true;
  }
  if (year % 100 === 0) {
    return false;
  }
  return year % 4 === 0;
}

export function daysInMonth(year: number, month: number): number {
  if (month === 2) {
    return isLeapYear(year) ? 29 : 28;
  }
  if (month === 4 || month === 6 || month === 9 || month === 11) {
    return 30;
  }
  return 31;
}

export function checkRange(label: string, value: number, min: number, max: number): number {
  if (value < min || value > max) {
    throw new LogParseError(`${label} ${value} is outside ${min} to ${max}`);
  }
  return value;
}

export function checkDay(year: number, month: number, day: number): number {
  return checkRange("day", day, 1, daysInMonth(year, month));
}

export function parseTimestamp(text: string): Timestamp {
  const match = LOG_PATTERN.exec(text);
  if (match === null) {
    throw new LogParseError(`bad timestamp "${text}"`);
  }
  const year = checkRange("year", Number(match[3]), MIN_YEAR, 9999);
  const month = monthNumber(match[2] as string);
  return {
    year,
    month,
    day: checkDay(year, month, Number(match[1])),
    hour: checkRange("hour", Number(match[4]), 0, 23),
    minute: checkRange("minute", Number(match[5]), 0, 59),
    second: checkRange("second", Number(match[6]), 0, 59),
  };
}

export function boundaryField(text: string, label: string, value: number, min: number, max: number): number {
  if (value < min || value > max) {
    throw new UsageError(`bad time "${text}": ${label} ${value} is outside ${min} to ${max}`);
  }
  return value;
}

export function parseBoundary(text: string): Timestamp {
  const match = BOUNDARY_PATTERN.exec(text);
  if (match === null) {
    throw new UsageError(`bad time "${text}"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]`);
  }
  const year = Number(match[1]);
  const month = boundaryField(text, "month", Number(match[2]), 1, 12);
  return {
    year,
    month,
    day: boundaryField(text, "day", Number(match[3]), 1, daysInMonth(year, month)),
    hour: boundaryField(text, "hour", Number(match[4] ?? "0"), 0, 23),
    minute: boundaryField(text, "minute", Number(match[5] ?? "0"), 0, 59),
    second: boundaryField(text, "second", Number(match[6] ?? "0"), 0, 59),
  };
}

export function timestampKey(timestamp: Timestamp): number {
  const date = timestamp.year * 10000 + timestamp.month * 100 + timestamp.day;
  const time = timestamp.hour * 10000 + timestamp.minute * 100 + timestamp.second;
  return date * 1000000 + time;
}

export function daysBeforeYear(year: number): number {
  let days = 0;
  for (let current = MIN_YEAR; current < year; current += 1) {
    days += isLeapYear(current) ? 366 : 365;
  }
  return days;
}

export function daysBeforeMonth(year: number, month: number): number {
  let days = 0;
  for (let current = 1; current < month; current += 1) {
    days += daysInMonth(year, current);
  }
  return days;
}

export function toEpochSeconds(timestamp: Timestamp): number {
  const days =
    daysBeforeYear(timestamp.year) +
    daysBeforeMonth(timestamp.year, timestamp.month) +
    (timestamp.day - 1);
  return days * 86400 + timestamp.hour * 3600 + timestamp.minute * 60 + timestamp.second;
}

export const WEEKDAYS = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"];

export function weekdayName(timestamp: Timestamp): string {
  const days = Math.floor(toEpochSeconds(timestamp) / 86400);
  return WEEKDAYS[days % 7] as string;
}

export function compareTimestamps(a: Timestamp, b: Timestamp): number {
  return timestampKey(a) - timestampKey(b);
}

export function pad(value: number, width: number): string {
  return String(value).padStart(width, "0");
}

export function bucketLabel(timestamp: Timestamp, bucket: string): string {
  const month = `${pad(timestamp.year, 4)}-${pad(timestamp.month, 2)}`;
  const day = `${month}-${pad(timestamp.day, 2)}`;
  const hour = `${day} ${pad(timestamp.hour, 2)}:00`;
  if (bucket === "month") {
    return month;
  }
  if (bucket === "day") {
    return day;
  }
  if (bucket === "hour") {
    return hour;
  }
  return `${day} ${pad(timestamp.hour, 2)}:${pad(timestamp.minute, 2)}`;
}
