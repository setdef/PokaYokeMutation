import { describe, expect, it } from "vitest";
import { STATUS_TEXT, describeStatus } from "../src/status-text.js";

describe("describeStatus", () => {
  it("adds the standard text to a known code", () => {
    for (const [code, text] of Object.entries(STATUS_TEXT)) {
      expect(describeStatus(code)).toBe(`${code} ${text}`);
    }
  });

  it("spells out a few codes", () => {
    expect(describeStatus("200")).toBe("200 OK");
    expect(describeStatus("201")).toBe("201 Created");
    expect(describeStatus("204")).toBe("204 No Content");
    expect(describeStatus("206")).toBe("206 Partial Content");
    expect(describeStatus("301")).toBe("301 Moved Permanently");
    expect(describeStatus("302")).toBe("302 Found");
    expect(describeStatus("304")).toBe("304 Not Modified");
    expect(describeStatus("400")).toBe("400 Bad Request");
    expect(describeStatus("401")).toBe("401 Unauthorized");
    expect(describeStatus("403")).toBe("403 Forbidden");
    expect(describeStatus("404")).toBe("404 Not Found");
    expect(describeStatus("429")).toBe("429 Too Many Requests");
    expect(describeStatus("500")).toBe("500 Internal Server Error");
    expect(describeStatus("502")).toBe("502 Bad Gateway");
    expect(describeStatus("503")).toBe("503 Service Unavailable");
    expect(describeStatus("504")).toBe("504 Gateway Timeout");
  });

  it("leaves an unknown code alone", () => {
    expect(describeStatus("418")).toBe("418");
  });
});
