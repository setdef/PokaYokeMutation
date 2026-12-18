package logsum

import org.scalatest.funspec.AnyFunSpec
import Paths.*

class PathsSpec extends AnyFunSpec {
  describe("normalizeSegment") {
    it("replaces numbers, uuids, and long hashes") {
      assert(normalizeSegment("42") == ":id")
      assert(normalizeSegment("123e4567-e89b-12d3-a456-426614174000") == ":uuid")
      assert(normalizeSegment("123E4567-E89B-12D3-A456-426614174000") == ":uuid")
      assert(normalizeSegment("0123456789abcdef") == ":hash")
      assert(normalizeSegment("0123456789ABCDEF0") == ":hash")
    }

    it("keeps other segments") {
      assert(normalizeSegment("users") == "users")
      assert(normalizeSegment("42a") == "42a")
      assert(normalizeSegment("a42") == "a42")
      assert(normalizeSegment("0123456789abcde") == "0123456789abcde")
      assert(normalizeSegment("") == "")
      assert(normalizeSegment("x123e4567-e89b-12d3-a456-426614174000") == "x123e4567-e89b-12d3-a456-426614174000")
      assert(normalizeSegment("123e4567-e89b-12d3-a456-426614174000x") == "123e4567-e89b-12d3-a456-426614174000x")
      assert(normalizeSegment("x0123456789abcdef") == "x0123456789abcdef")
      assert(normalizeSegment("0123456789abcdefx") == "0123456789abcdefx")
    }
  }

  describe("normalizePath") {
    it("normalizes each segment") {
      assert(normalizePath("/users/42/orders/7") == "/users/:id/orders/:id")
      assert(normalizePath("/") == "/")
      assert(normalizePath("/a/b") == "/a/b")
    }
  }

  describe("limitDepth") {
    it("keeps a path when depth is 0") {
      assert(limitDepth("/a/b/c", 0) == "/a/b/c")
    }

    it("keeps a path that is no deeper than the depth") {
      assert(limitDepth("/a/b", 2) == "/a/b")
      assert(limitDepth("/a", 2) == "/a")
      assert(limitDepth("/", 1) == "/")
    }

    it("cuts a deeper path") {
      assert(limitDepth("/a/b/c", 2) == "/a/b/*")
      assert(limitDepth("/a/b", 1) == "/a/*")
    }
  }

  describe("extensionOf") {
    it("returns the lowercase extension of the last segment") {
      assert(extensionOf("/a/logo.PNG") == "png")
      assert(extensionOf("/a.b/c") == "")
      assert(extensionOf("/a/b.tar.gz") == "gz")
      assert(extensionOf("index.html") == "html")
      assert(extensionOf("/a/") == "")
    }
  }

  describe("kindOf") {
    it("treats a trailing slash as a page") {
      assert(kindOf("/") == "page")
      assert(kindOf("/docs/") == "page")
    }

    it("treats paths under /api/ as api") {
      assert(kindOf("/api/users") == "api")
      assert(kindOf("/api/users.json") == "api")
      assert(kindOf("/apix/users") == "other")
    }

    it("looks up the extension") {
      for ((extension, kind) <- KINDS) {
        assert(kindOf(s"/file.$extension") == kind)
      }
      assert(kindOf("/file.zip") == "other")
      assert(kindOf("/file") == "other")
    }
  }

  describe("refererHost") {
    it("returns direct for no referer") {
      assert(refererHost("") == "direct")
    }

    it("returns the lowercase host of a web address") {
      assert(refererHost("https://Example.com/start?x=1") == "example.com")
      assert(refererHost("http://a.b:8080/") == "a.b")
      assert(refererHost("HTTP://Q.example?x") == "q.example")
      assert(refererHost("https://h.example#frag") == "h.example")
    }

    it("returns other for anything else") {
      assert(refererHost("android-app://com.example") == "other")
      assert(refererHost("see https://example.com") == "other")
      assert(refererHost("ftp://example.com") == "other")
    }
  }
}
