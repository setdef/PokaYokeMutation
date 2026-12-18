import { UsageError } from "./errors.js";
import { parseHostList, parseMethodList, parseMinSeconds, parseStatusList } from "./filters.js";
import { BUCKETS } from "./timestamp.js";
import type { Options } from "./types.js";

export const SECTIONS = [
  "status", "class", "method", "path", "host", "agent", "hour",
  "latency", "slow", "large", "errors", "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
];
export const FORMATS = ["text", "json", "csv", "markdown"];
export const DEFAULT_TOP = 10;

export function needValue(name: string, value: string | undefined): string {
  if (value === undefined) {
    throw new UsageError(`${name} needs a value`);
  }
  return value;
}

export function parseWholeNumber(name: string, text: string, least: number): number {
  const number = Number(text);
  if (text.trim() === "" || !Number.isInteger(number) || number < least) {
    throw new UsageError(`${name} must be a whole number of at least ${least}, not "${text}"`);
  }
  return number;
}

export function parseTop(text: string): number {
  return parseWholeNumber("--top", text, 1);
}

export function parseSections(text: string): string[] {
  const names = text.split(",");
  for (const name of names) {
    if (!SECTIONS.includes(name)) {
      throw new UsageError(`unknown section "${name}"; choose from ${SECTIONS.join(", ")}`);
    }
  }
  return names;
}

export function parseChoice(name: string, text: string, choices: string[]): string {
  if (!choices.includes(text)) {
    throw new UsageError(`${name} must be one of ${choices.join(", ")}, not "${text}"`);
  }
  return text;
}

export function defaultOptions(): Options {
  return {
    file: "",
    sections: SECTIONS,
    top: DEFAULT_TOP,
    help: false,
    format: "text",
    bucket: "hour",
    methods: [],
    statuses: [],
    hosts: [],
    pathPrefix: "",
    minSeconds: 0,
    normalize: false,
    noBots: false,
    depth: 0,
    minCount: 1,
    since: "",
    until: "",
  };
}

export const VALUE_OPTIONS = [
  "--top", "-n", "--sections", "-s", "--format", "-f", "--bucket", "-b",
  "--method", "--status", "--host", "--slower-than", "--depth", "--min-count", "--path-prefix", "--since", "--until",
];

export function applyValueOption(options: Options, name: string, value: string): void {
  switch (name) {
    case "--top":
    case "-n":
      options.top = parseTop(value);
      break;
    case "--sections":
    case "-s":
      options.sections = parseSections(value);
      break;
    case "--format":
    case "-f":
      options.format = parseChoice("--format", value, FORMATS);
      break;
    case "--bucket":
    case "-b":
      options.bucket = parseChoice("--bucket", value, BUCKETS);
      break;
    case "--method":
      options.methods = parseMethodList(value);
      break;
    case "--status":
      options.statuses = parseStatusList(value);
      break;
    case "--host":
      options.hosts = parseHostList(value);
      break;
    case "--slower-than":
      options.minSeconds = parseMinSeconds(value);
      break;
    case "--depth":
      options.depth = parseWholeNumber("--depth", value, 0);
      break;
    case "--min-count":
      options.minCount = parseWholeNumber("--min-count", value, 1);
      break;
    case "--path-prefix":
      options.pathPrefix = value;
      break;
    case "--since":
      options.since = value;
      break;
    case "--until":
      options.until = value;
      break;
    default:
      throw new UsageError(`unknown option "${name}"`);
  }
}

export function applyArgument(options: Options, argv: string[], index: number): number {
  const argument = argv[index] as string;
  if (argument === "--help" || argument === "-h") {
    options.help = true;
    return 1;
  }
  if (argument === "--no-bots") {
    options.noBots = true;
    return 1;
  }
  if (argument === "--normalize") {
    options.normalize = true;
    return 1;
  }
  if (VALUE_OPTIONS.includes(argument)) {
    applyValueOption(options, argument, needValue(argument, argv[index + 1]));
    return 2;
  }
  if (argument.startsWith("-")) {
    throw new UsageError(`unknown option "${argument}"`);
  }
  if (options.file !== "") {
    throw new UsageError("only one file may be given");
  }
  options.file = argument;
  return 1;
}

export function parseOptions(argv: string[]): Options {
  const options = defaultOptions();
  let index = 0;
  while (index < argv.length) {
    index += applyArgument(options, argv, index);
  }
  if (!options.help && options.file === "") {
    throw new UsageError("no file given");
  }
  return options;
}

export function usage(): string {
  return [
    "Usage: logsum [options] FILE",
    "",
    "Options:",
    `  -s, --sections LIST   sections to print: ${SECTIONS.join(", ")} (default: all)`,
    `  -n, --top N           rows per section (default: ${DEFAULT_TOP})`,
    `  -f, --format NAME     ${FORMATS.join(", ")} (default: text)`,
    `  -b, --bucket NAME     time bucket for the hour section: ${BUCKETS.join(", ")} (default: hour)`,
    "      --method LIST     keep only these methods, such as GET,POST",
    "      --status LIST     keep only these statuses, such as 404 or 5xx",
    "      --host LIST       keep only these hosts",
    "      --slower-than S   keep only requests that took at least S seconds",
    "      --depth N         group paths by their first N segments (default: 0, all)",
    "      --min-count N     hide rows with fewer than N requests (default: 1)",
    "      --no-bots         drop requests from crawlers and spiders",
    "      --normalize       group paths such as /users/42 as /users/:id",
    "      --path-prefix P   keep only paths that start with P",
    "      --since TIME      keep requests at or after TIME (YYYY-MM-DD[THH:MM[:SS]])",
    "      --until TIME      keep requests before TIME",
    "  -h, --help            print this help",
  ].join("\n");
}
