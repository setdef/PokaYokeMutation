import { describe, expect, it } from "vitest";
import { extensionOf, kindOf, limitDepth, normalizePath, normalizeSegment, refererHost, KINDS } from "../src/paths.js";

describe("normalizeSegment", () => {
  it("replaces numbers, uuids, and long hashes", () => {
    expect(normalizeSegment("42")).toBe(":id");
    expect(normalizeSegment("123e4567-e89b-12d3-a456-426614174000")).toBe(":uuid");
    expect(normalizeSegment("123E4567-E89B-12D3-A456-426614174000")).toBe(":uuid");
    expect(normalizeSegment("0123456789abcdef")).toBe(":hash");
    expect(normalizeSegment("0123456789ABCDEF0")).toBe(":hash");
  });

  it("keeps other segments", () => {
    expect(normalizeSegment("users")).toBe("users");
    expect(normalizeSegment("42a")).toBe("42a");
    expect(normalizeSegment("a42")).toBe("a42");
    expect(normalizeSegment("0123456789abcde")).toBe("0123456789abcde");
    expect(normalizeSegment("")).toBe("");
    expect(normalizeSegment("x123e4567-e89b-12d3-a456-426614174000")).toBe("x123e4567-e89b-12d3-a456-426614174000");
    expect(normalizeSegment("123e4567-e89b-12d3-a456-426614174000x")).toBe("123e4567-e89b-12d3-a456-426614174000x");
    expect(normalizeSegment("x0123456789abcdef")).toBe("x0123456789abcdef");
    expect(normalizeSegment("0123456789abcdefx")).toBe("0123456789abcdefx");
  });
});

describe("normalizePath", () => {
  it("normalizes each segment", () => {
    expect(normalizePath("/users/42/orders/7")).toBe("/users/:id/orders/:id");
    expect(normalizePath("/")).toBe("/");
    expect(normalizePath("/a/b")).toBe("/a/b");
  });
});

describe("limitDepth", () => {
  it("keeps a path when depth is 0", () => {
    expect(limitDepth("/a/b/c", 0)).toBe("/a/b/c");
  });

  it("keeps a path that is no deeper than the depth", () => {
    expect(limitDepth("/a/b", 2)).toBe("/a/b");
    expect(limitDepth("/a", 2)).toBe("/a");
    expect(limitDepth("/", 1)).toBe("/");
  });

  it("cuts a deeper path", () => {
    expect(limitDepth("/a/b/c", 2)).toBe("/a/b/*");
    expect(limitDepth("/a/b", 1)).toBe("/a/*");
  });
});

describe("extensionOf", () => {
  it("returns the lowercase extension of the last segment", () => {
    expect(extensionOf("/a/logo.PNG")).toBe("png");
    expect(extensionOf("/a.b/c")).toBe("");
    expect(extensionOf("/a/b.tar.gz")).toBe("gz");
    expect(extensionOf("index.html")).toBe("html");
    expect(extensionOf("/a/")).toBe("");
  });
});

describe("kindOf", () => {
  it("treats a trailing slash as a page", () => {
    expect(kindOf("/")).toBe("page");
    expect(kindOf("/docs/")).toBe("page");
  });

  it("treats paths under /api/ as api", () => {
    expect(kindOf("/api/users")).toBe("api");
    expect(kindOf("/api/users.json")).toBe("api");
    expect(kindOf("/apix/users")).toBe("other");
  });

  it("looks up the extension", () => {
    for (const [extension, kind] of Object.entries(KINDS)) {
      expect(kindOf(`/file.${extension}`)).toBe(kind);
    }
    expect(kindOf("/file.zip")).toBe("other");
    expect(kindOf("/file")).toBe("other");
  });
});

describe("refererHost", () => {
  it("returns direct for no referer", () => {
    expect(refererHost("")).toBe("direct");
  });

  it("returns the lowercase host of a web address", () => {
    expect(refererHost("https://Example.com/start?x=1")).toBe("example.com");
    expect(refererHost("http://a.b:8080/")).toBe("a.b");
    expect(refererHost("HTTP://Q.example?x")).toBe("q.example");
    expect(refererHost("https://h.example#frag")).toBe("h.example");
  });

  it("returns other for anything else", () => {
    expect(refererHost("android-app://com.example")).toBe("other");
    expect(refererHost("see https://example.com")).toBe("other");
    expect(refererHost("ftp://example.com")).toBe("other");
  });
});
