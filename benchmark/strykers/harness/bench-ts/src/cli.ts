import { readFileSync } from "node:fs";
import { summarize } from "./aggregate.js";
import { UsageError } from "./errors.js";
import { applyFilters, buildFilters } from "./filters.js";
import { parseOptions, usage } from "./options.js";
import { parseLines } from "./parser.js";
import { render } from "./render.js";
import { buildTables } from "./tables.js";

export interface Streams {
  readFile: (path: string) => string;
  out: (text: string) => void;
  err: (text: string) => void;
}

export function splitLines(text: string): string[] {
  const lines = text.split("\n");
  if (lines[lines.length - 1] === "") {
    lines.pop();
  }
  return lines.map((line) => line.replace(/\r$/, ""));
}

export function isFileError(error: unknown): boolean {
  return error instanceof Error && "code" in error;
}

export function summaryOf(text: string, options: ReturnType<typeof parseOptions>) {
  const parsed = parseLines(splitLines(text));
  const entries = applyFilters(parsed.entries, buildFilters(options));
  return summarize(entries, parsed.errors, options.top, options.bucket, options.normalize, options.depth);
}

export function run(argv: string[], streams: Streams): number {
  try {
    const options = parseOptions(argv);
    if (options.help) {
      streams.out(usage() + "\n");
      return 0;
    }
    const summary = summaryOf(streams.readFile(options.file), options);
    const tables = buildTables(options.sections, summary, options.top, options.minCount);
    streams.out(render(options.format, summary, tables));
    return summary.errors.length === 0 ? 0 : 1;
  } catch (error) {
    if (error instanceof UsageError) {
      streams.err(`logsum: ${error.message}\n${usage()}\n`);
      return 2;
    }
    if (isFileError(error)) {
      streams.err(`logsum: cannot read file: ${(error as Error).message}\n`);
      return 2;
    }
    throw error;
  }
}

export function realStreams(): Streams {
  return {
    readFile: (path) => readFileSync(path, "utf8"),
    out: (text) => process.stdout.write(text),
    err: (text) => process.stderr.write(text),
  };
}
