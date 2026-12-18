const NUMBER_SEGMENT = /^\d+$/;
const UUID_SEGMENT = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const HASH_SEGMENT = /^[0-9a-f]{16,}$/i;
const REFERER_PATTERN = /^https?:\/\/([^/:?#]+)/i;

export const KINDS: Record<string, string> = {
  html: "page",
  htm: "page",
  css: "style",
  js: "script",
  mjs: "script",
  png: "image",
  jpg: "image",
  jpeg: "image",
  gif: "image",
  svg: "image",
  webp: "image",
  ico: "image",
  woff: "font",
  woff2: "font",
  json: "data",
  xml: "data",
};

export function normalizeSegment(segment: string): string {
  if (NUMBER_SEGMENT.test(segment)) {
    return ":id";
  }
  if (UUID_SEGMENT.test(segment)) {
    return ":uuid";
  }
  if (HASH_SEGMENT.test(segment)) {
    return ":hash";
  }
  return segment;
}

export function limitDepth(path: string, depth: number): string {
  if (depth === 0) {
    return path;
  }
  const segments = path.split("/");
  if (segments.length <= depth + 1) {
    return path;
  }
  return segments.slice(0, depth + 1).join("/") + "/*";
}

export function normalizePath(path: string): string {
  return path.split("/").map(normalizeSegment).join("/");
}

export function extensionOf(path: string): string {
  const name = path.slice(path.lastIndexOf("/") + 1);
  const dot = name.lastIndexOf(".");
  if (dot === -1) {
    return "";
  }
  return name.slice(dot + 1).toLowerCase();
}

export function kindOf(path: string): string {
  if (path.endsWith("/")) {
    return "page";
  }
  if (path.startsWith("/api/")) {
    return "api";
  }
  return KINDS[extensionOf(path)] ?? "other";
}

export function refererHost(referer: string): string {
  if (referer === "") {
    return "direct";
  }
  const match = REFERER_PATTERN.exec(referer);
  if (match === null) {
    return "other";
  }
  return (match[1] as string).toLowerCase();
}
