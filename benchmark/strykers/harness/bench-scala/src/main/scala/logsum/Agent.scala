package logsum

import java.util.Locale

object Agent {
  def osFamily(agent: String): String = {
    val lower = agent.toLowerCase(Locale.ROOT)
    if (lower.contains("android")) {
      return "Android"
    }
    if (lower.contains("iphone") || lower.contains("ipad")) {
      return "iOS"
    }
    if (lower.contains("windows")) {
      return "Windows"
    }
    if (lower.contains("mac os x") || lower.contains("macintosh")) {
      return "macOS"
    }
    if (lower.contains("linux")) {
      return "Linux"
    }
    "unknown"
  }

  def agentFamily(agent: String): String = {
    if (agent == "") {
      return "none"
    }
    val lower = agent.toLowerCase(Locale.ROOT)
    if (lower.contains("bot") || lower.contains("spider") || lower.contains("crawler")) {
      return "bot"
    }
    if (lower.startsWith("curl/") || lower.startsWith("wget/")) {
      return "tool"
    }
    if (lower.contains("edg/")) {
      return "Edge"
    }
    if (lower.contains("firefox/")) {
      return "Firefox"
    }
    if (lower.contains("chrome/")) {
      return "Chrome"
    }
    if (lower.contains("safari/")) {
      return "Safari"
    }
    "other"
  }
}
