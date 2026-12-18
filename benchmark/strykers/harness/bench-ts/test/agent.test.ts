import { describe, expect, it } from "vitest";
import { agentFamily, osFamily } from "../src/agent.js";

describe("agentFamily", () => {
  it.each([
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
    ["Lynx/2.9", "other"],
  ])("sorts %j as %s", (agent, family) => {
    expect(agentFamily(agent)).toBe(family);
  });

  it("ignores case", () => {
    expect(agentFamily("GOOGLEBOT")).toBe("bot");
    expect(agentFamily("CURL/8")).toBe("tool");
    expect(agentFamily("FIREFOX/1")).toBe("Firefox");
  });

  it("puts a bot before a browser", () => {
    expect(agentFamily("Chrome/1 bot")).toBe("bot");
  });
});

describe("osFamily", () => {
  it.each([
    ["Mozilla/5.0 (Linux; Android 14)", "Android"],
    ["Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", "iOS"],
    ["Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X)", "iOS"],
    ["Mozilla/5.0 (Windows NT 10.0)", "Windows"],
    ["Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)", "macOS"],
    ["Mozilla/5.0 (Mac OS X)", "macOS"],
    ["Mozilla/5.0 (X11; Linux x86_64)", "Linux"],
    ["curl/8.4.0", "unknown"],
    ["", "unknown"],
  ])("sorts %j as %s", (agent, family) => {
    expect(osFamily(agent)).toBe(family);
  });
});
