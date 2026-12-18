package logsum

object StatusText {
  val STATUS_TEXT: Map[Int, String] = Map(
    200 -> "OK",
    201 -> "Created",
    204 -> "No Content",
    206 -> "Partial Content",
    301 -> "Moved Permanently",
    302 -> "Found",
    304 -> "Not Modified",
    400 -> "Bad Request",
    401 -> "Unauthorized",
    403 -> "Forbidden",
    404 -> "Not Found",
    429 -> "Too Many Requests",
    500 -> "Internal Server Error",
    502 -> "Bad Gateway",
    503 -> "Service Unavailable",
    504 -> "Gateway Timeout",
  )

  def describeStatus(code: String): String = {
    val text = code.toIntOption.flatMap(STATUS_TEXT.get)
    text match {
      case None        => code
      case Some(words) => s"$code $words"
    }
  }
}
