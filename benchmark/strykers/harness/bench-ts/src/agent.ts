export function osFamily(agent: string): string {
  const lower = agent.toLowerCase();
  if (lower.includes("android")) {
    return "Android";
  }
  if (lower.includes("iphone") || lower.includes("ipad")) {
    return "iOS";
  }
  if (lower.includes("windows")) {
    return "Windows";
  }
  if (lower.includes("mac os x") || lower.includes("macintosh")) {
    return "macOS";
  }
  if (lower.includes("linux")) {
    return "Linux";
  }
  return "unknown";
}

export function agentFamily(agent: string): string {
  if (agent === "") {
    return "none";
  }
  const lower = agent.toLowerCase();
  if (lower.includes("bot") || lower.includes("spider") || lower.includes("crawler")) {
    return "bot";
  }
  if (lower.startsWith("curl/") || lower.startsWith("wget/")) {
    return "tool";
  }
  if (lower.includes("edg/")) {
    return "Edge";
  }
  if (lower.includes("firefox/")) {
    return "Firefox";
  }
  if (lower.includes("chrome/")) {
    return "Chrome";
  }
  if (lower.includes("safari/")) {
    return "Safari";
  }
  return "other";
}
