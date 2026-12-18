# frozen_string_literal: true

require "test_helper"

describe "normalize_segment" do
  it "replaces numbers, uuids, and long hashes" do
    assert_equal ":id", Logsum.normalize_segment("42")
    assert_equal ":uuid", Logsum.normalize_segment("123e4567-e89b-12d3-a456-426614174000")
    assert_equal ":uuid", Logsum.normalize_segment("123E4567-E89B-12D3-A456-426614174000")
    assert_equal ":hash", Logsum.normalize_segment("0123456789abcdef")
    assert_equal ":hash", Logsum.normalize_segment("0123456789ABCDEF0")
  end

  it "keeps other segments" do
    assert_equal "users", Logsum.normalize_segment("users")
    assert_equal "42a", Logsum.normalize_segment("42a")
    assert_equal "a42", Logsum.normalize_segment("a42")
    assert_equal "0123456789abcde", Logsum.normalize_segment("0123456789abcde")
    assert_equal "", Logsum.normalize_segment("")
    assert_equal "x123e4567-e89b-12d3-a456-426614174000", Logsum.normalize_segment("x123e4567-e89b-12d3-a456-426614174000")
    assert_equal "123e4567-e89b-12d3-a456-426614174000x", Logsum.normalize_segment("123e4567-e89b-12d3-a456-426614174000x")
    assert_equal "x0123456789abcdef", Logsum.normalize_segment("x0123456789abcdef")
    assert_equal "0123456789abcdefx", Logsum.normalize_segment("0123456789abcdefx")
  end
end

describe "normalize_path" do
  it "normalizes each segment" do
    assert_equal "/users/:id/orders/:id", Logsum.normalize_path("/users/42/orders/7")
    assert_equal "/", Logsum.normalize_path("/")
    assert_equal "/a/b", Logsum.normalize_path("/a/b")
  end
end

describe "limit_depth" do
  it "keeps a path when depth is 0" do
    assert_equal "/a/b/c", Logsum.limit_depth("/a/b/c", 0)
  end

  it "keeps a path that is no deeper than the depth" do
    assert_equal "/a/b", Logsum.limit_depth("/a/b", 2)
    assert_equal "/a", Logsum.limit_depth("/a", 2)
    assert_equal "/", Logsum.limit_depth("/", 1)
  end

  it "cuts a deeper path" do
    assert_equal "/a/b/*", Logsum.limit_depth("/a/b/c", 2)
    assert_equal "/a/*", Logsum.limit_depth("/a/b", 1)
  end
end

describe "extension_of" do
  it "returns the lowercase extension of the last segment" do
    assert_equal "png", Logsum.extension_of("/a/logo.PNG")
    assert_equal "", Logsum.extension_of("/a.b/c")
    assert_equal "gz", Logsum.extension_of("/a/b.tar.gz")
    assert_equal "html", Logsum.extension_of("index.html")
    assert_equal "", Logsum.extension_of("/a/")
  end
end

describe "kind_of" do
  it "treats a trailing slash as a page" do
    assert_equal "page", Logsum.kind_of("/")
    assert_equal "page", Logsum.kind_of("/docs/")
  end

  it "treats paths under /api/ as api" do
    assert_equal "api", Logsum.kind_of("/api/users")
    assert_equal "api", Logsum.kind_of("/api/users.json")
    assert_equal "other", Logsum.kind_of("/apix/users")
  end

  it "looks up the extension" do
    Logsum::KINDS.each do |extension, kind|
      assert_equal kind, Logsum.kind_of("/file.#{extension}")
    end
    assert_equal "other", Logsum.kind_of("/file.zip")
    assert_equal "other", Logsum.kind_of("/file")
  end
end

describe "referer_host" do
  it "returns direct for no referer" do
    assert_equal "direct", Logsum.referer_host("")
  end

  it "returns the lowercase host of a web address" do
    assert_equal "example.com", Logsum.referer_host("https://Example.com/start?x=1")
    assert_equal "a.b", Logsum.referer_host("http://a.b:8080/")
    assert_equal "q.example", Logsum.referer_host("HTTP://Q.example?x")
    assert_equal "h.example", Logsum.referer_host("https://h.example#frag")
  end

  it "returns other for anything else" do
    assert_equal "other", Logsum.referer_host("android-app://com.example")
    assert_equal "other", Logsum.referer_host("see https://example.com")
    assert_equal "other", Logsum.referer_host("ftp://example.com")
  end
end
