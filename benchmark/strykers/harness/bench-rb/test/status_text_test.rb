# frozen_string_literal: true

require "test_helper"

describe "describe_status" do
  it "adds the standard text to a known code" do
    Logsum::STATUS_TEXT.each do |code, text|
      assert_equal "#{code} #{text}", Logsum.describe_status(code.to_s)
    end
  end

  it "spells out a few codes" do
    assert_equal "200 OK", Logsum.describe_status("200")
    assert_equal "201 Created", Logsum.describe_status("201")
    assert_equal "204 No Content", Logsum.describe_status("204")
    assert_equal "206 Partial Content", Logsum.describe_status("206")
    assert_equal "301 Moved Permanently", Logsum.describe_status("301")
    assert_equal "302 Found", Logsum.describe_status("302")
    assert_equal "304 Not Modified", Logsum.describe_status("304")
    assert_equal "400 Bad Request", Logsum.describe_status("400")
    assert_equal "401 Unauthorized", Logsum.describe_status("401")
    assert_equal "403 Forbidden", Logsum.describe_status("403")
    assert_equal "404 Not Found", Logsum.describe_status("404")
    assert_equal "429 Too Many Requests", Logsum.describe_status("429")
    assert_equal "500 Internal Server Error", Logsum.describe_status("500")
    assert_equal "502 Bad Gateway", Logsum.describe_status("502")
    assert_equal "503 Service Unavailable", Logsum.describe_status("503")
    assert_equal "504 Gateway Timeout", Logsum.describe_status("504")
  end

  it "leaves an unknown code alone" do
    assert_equal "418", Logsum.describe_status("418")
  end
end
