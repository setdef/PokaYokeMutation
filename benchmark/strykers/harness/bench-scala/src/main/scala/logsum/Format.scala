package logsum

import java.math.{BigDecimal, RoundingMode}
import java.text.Collator
import java.util.Locale

object Format {
  private val collator = Collator.getInstance(Locale.ROOT)

  // JavaScript's localeCompare, which compares by the root locale's collation.
  def localeCompare(a: String, b: String): Int = collator.compare(a, b)

  // JavaScript's toFixed rounds the exact binary value of a number, with a tie rounded up.
  def toFixed(number: Double, digits: Int): String =
    new BigDecimal(number).setScale(digits, RoundingMode.HALF_UP).toPlainString

  def formatBytes(bytes: Long): String = {
    if (bytes < 1024) {
      return s"$bytes B"
    }
    if (bytes < 1024 * 1024) {
      return s"${toFixed(bytes / 1024.0, 1)} KiB"
    }
    if (bytes < 1024 * 1024 * 1024) {
      return s"${toFixed(bytes / (1024.0 * 1024), 1)} MiB"
    }
    s"${toFixed(bytes / (1024.0 * 1024 * 1024), 1)} GiB"
  }

  def formatPercent(count: Long, total: Long): String = {
    if (total == 0) {
      return "0.0%"
    }
    s"${toFixed((count * 100.0) / total, 1)}%"
  }

  def formatSeconds(seconds: Double): String = {
    if (seconds < 1) {
      return s"${toFixed(seconds * 1000, 0)} ms"
    }
    s"${toFixed(seconds, 2)} s"
  }

  def bar(count: Long, most: Long, width: Int): String = {
    if (most == 0) {
      return ""
    }
    "#" * math.round((count.toDouble / most) * width).toInt
  }

  def formatDuration(totalSeconds: Long): String = {
    val hours = totalSeconds / 3600
    val minutes = (totalSeconds % 3600) / 60
    val seconds = totalSeconds % 60
    if (hours > 0) {
      return f"${hours}h $minutes%02dm $seconds%02ds"
    }
    if (minutes > 0) {
      return f"${minutes}m $seconds%02ds"
    }
    s"${seconds}s"
  }

  def markdownCell(text: String): String = text.replace("|", "\\|")

  def padLeft(text: String, width: Int): String = text.reverse.padTo(width, ' ').reverse

  def padRight(text: String, width: Int): String = text.padTo(width, ' ')

  def csvField(text: String): String = {
    if ("[\",\n]".r.findFirstIn(text).isDefined) {
      return s"\"${text.replace("\"", "\"\"")}\""
    }
    text
  }
}
