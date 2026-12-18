# frozen_string_literal: true

require "test_helper"

describe "agent_family" do
  [
    ["", "none"],
    ["Googlebot/2.1", "bot"],
    ["Some Spider 1.0", "bot"],
    ["WebCrawler", "bot"],
    ["curl/8.4.0", "tool"],
    ["Wget/1.21", "tool"],
    ["Mozilla/5.0 Chrome/120.0 Safari/537.36 Edg/120.0", "Edge"],
    ["Mozilla/5.0 Gecko/20100101 Firefox/121.0", "Firefox"],
    ["Mozilla/5.0 Chrome/120.0 Safari/537.36", "Chrome"],
    ["Mozilla/5.0 Version/17.0 Safari/605.1.15", "Safari"],
    ["Lynx/2.9", "other"]
  ].each do |agent, family|
    it "sorts #{agent.inspect} as #{family}" do
      assert_equal family, Logsum.agent_family(agent)
    end
  end

  it "ignores case" do
    assert_equal "bot", Logsum.agent_family("GOOGLEBOT")
    assert_equal "tool", Logsum.agent_family("CURL/8")
    assert_equal "Firefox", Logsum.agent_family("FIREFOX/1")
  end

  it "puts a bot before a browser" do
    assert_equal "bot", Logsum.agent_family("Chrome/1 bot")
  end
end

describe "os_family" do
  [
    ["Mozilla/5.0 (Linux; Android 14)", "Android"],
    ["Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", "iOS"],
    ["Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X)", "iOS"],
    ["Mozilla/5.0 (Windows NT 10.0)", "Windows"],
    ["Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)", "macOS"],
    ["Mozilla/5.0 (Mac OS X)", "macOS"],
    ["Mozilla/5.0 (X11; Linux x86_64)", "Linux"],
    ["curl/8.4.0", "unknown"],
    ["", "unknown"]
  ].each do |agent, family|
    it "sorts #{agent.inspect} as #{family}" do
      assert_equal family, Logsum.os_family(agent)
    end
  end
end
