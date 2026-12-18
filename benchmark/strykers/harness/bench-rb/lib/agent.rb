# frozen_string_literal: true

module Logsum
  module_function

  def os_family(agent)
    lower = agent.downcase
    return "Android" if lower.include?("android")
    return "iOS" if lower.include?("iphone") || lower.include?("ipad")
    return "Windows" if lower.include?("windows")
    return "macOS" if lower.include?("mac os x") || lower.include?("macintosh")
    return "Linux" if lower.include?("linux")

    "unknown"
  end

  def agent_family(agent)
    return "none" if agent == ""

    lower = agent.downcase
    return "bot" if lower.include?("bot") || lower.include?("spider") || lower.include?("crawler")
    return "tool" if lower.start_with?("curl/") || lower.start_with?("wget/")
    return "Edge" if lower.include?("edg/")
    return "Firefox" if lower.include?("firefox/")
    return "Chrome" if lower.include?("chrome/")
    return "Safari" if lower.include?("safari/")

    "other"
  end
end
