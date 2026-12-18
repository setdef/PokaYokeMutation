import { afterEach, describe, expect, it, vi } from "vitest";

describe("main", () => {
  const argv = process.argv;
  const exitCode = process.exitCode;

  afterEach(() => {
    process.argv = argv;
    process.exitCode = exitCode;
    vi.restoreAllMocks();
    vi.resetModules();
  });

  it("runs the program on the arguments and sets the exit code", async () => {
    process.argv = ["node", "main.js", "--help"];
    const stdout = vi.spyOn(process.stdout, "write").mockImplementation(() => true);
    await import("../src/main.js");
    expect(stdout).toHaveBeenCalledWith(expect.stringContaining("Usage: logsum"));
    expect(process.exitCode).toBe(0);
  });

  it("sets a failing exit code", async () => {
    process.argv = ["node", "main.js"];
    const stderr = vi.spyOn(process.stderr, "write").mockImplementation(() => true);
    await import("../src/main.js");
    expect(stderr).toHaveBeenCalledWith(expect.stringContaining("no file given"));
    expect(process.exitCode).toBe(2);
  });
});
