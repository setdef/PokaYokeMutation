package logsum

import java.util.Locale

object Paths {
  private val NUMBER_SEGMENT = """^\d+\z""".r
  private val UUID_SEGMENT = """(?i)^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z""".r
  private val HASH_SEGMENT = """(?i)^[0-9a-f]{16,}\z""".r
  private val REFERER_PATTERN = """(?i)^https?://([^/:?#]+)""".r

  val KINDS: Map[String, String] = Map(
    "html" -> "page",
    "htm" -> "page",
    "css" -> "style",
    "js" -> "script",
    "mjs" -> "script",
    "png" -> "image",
    "jpg" -> "image",
    "jpeg" -> "image",
    "gif" -> "image",
    "svg" -> "image",
    "webp" -> "image",
    "ico" -> "image",
    "woff" -> "font",
    "woff2" -> "font",
    "json" -> "data",
    "xml" -> "data",
  )

  def normalizeSegment(segment: String): String = {
    if (NUMBER_SEGMENT.matches(segment)) {
      return ":id"
    }
    if (UUID_SEGMENT.matches(segment)) {
      return ":uuid"
    }
    if (HASH_SEGMENT.matches(segment)) {
      return ":hash"
    }
    segment
  }

  def limitDepth(path: String, depth: Int): String = {
    if (depth == 0) {
      return path
    }
    val segments = path.split("/", -1)
    if (segments.length <= depth + 1) {
      return path
    }
    segments.take(depth + 1).mkString("/") + "/*"
  }

  def normalizePath(path: String): String = path.split("/", -1).map(normalizeSegment).mkString("/")

  def extensionOf(path: String): String = {
    val name = path.substring(path.lastIndexOf("/") + 1)
    val dot = name.lastIndexOf(".")
    if (dot == -1) {
      return ""
    }
    name.substring(dot + 1).toLowerCase(Locale.ROOT)
  }

  def kindOf(path: String): String = {
    if (path.endsWith("/")) {
      return "page"
    }
    if (path.startsWith("/api/")) {
      return "api"
    }
    KINDS.getOrElse(extensionOf(path), "other")
  }

  def refererHost(referer: String): String = {
    if (referer == "") {
      return "direct"
    }
    val found = REFERER_PATTERN.findFirstMatchIn(referer)
    if (found.isEmpty) {
      return "other"
    }
    found.get.group(1).toLowerCase(Locale.ROOT)
  }
}
