package logsum

object Timestamps {
  val MONTHS: Seq[String] = Seq(
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
  )

  val MIN_YEAR = 1970

  val BUCKETS: Seq[String] = Seq("minute", "hour", "day", "month")

  private val LOG_PATTERN = """^(\d{2})/([A-Za-z]{3})/(\d{4}):(\d{2}):(\d{2}):(\d{2}) ([+-]\d{4})\z""".r
  private val BOUNDARY_PATTERN = """^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2}))?)?\z""".r

  def monthNumber(name: String): Int = {
    val index = MONTHS.indexOf(name)
    if (index == -1) {
      throw new LogParseError(s"unknown month \"$name\"")
    }
    index + 1
  }

  def isLeapYear(year: Int): Boolean = {
    if (year % 400 == 0) {
      return true
    }
    if (year % 100 == 0) {
      return false
    }
    year % 4 == 0
  }

  def daysInMonth(year: Int, month: Int): Int = {
    if (month == 2) {
      return if (isLeapYear(year)) 29 else 28
    }
    if (month == 4 || month == 6 || month == 9 || month == 11) {
      return 30
    }
    31
  }

  def checkRange(label: String, value: Int, min: Int, max: Int): Int = {
    if (value < min || value > max) {
      throw new LogParseError(s"$label $value is outside $min to $max")
    }
    value
  }

  def checkDay(year: Int, month: Int, day: Int): Int = checkRange("day", day, 1, daysInMonth(year, month))

  def parseTimestamp(text: String): Timestamp = {
    val found = LOG_PATTERN.findFirstMatchIn(text)
    if (found.isEmpty) {
      throw new LogParseError(s"bad timestamp \"$text\"")
    }
    val m = found.get
    val year = checkRange("year", m.group(3).toInt, MIN_YEAR, 9999)
    val month = monthNumber(m.group(2))
    Timestamp(
      year = year,
      month = month,
      day = checkDay(year, month, m.group(1).toInt),
      hour = checkRange("hour", m.group(4).toInt, 0, 23),
      minute = checkRange("minute", m.group(5).toInt, 0, 59),
      second = checkRange("second", m.group(6).toInt, 0, 59),
    )
  }

  def boundaryField(text: String, label: String, value: Int, min: Int, max: Int): Int = {
    if (value < min || value > max) {
      throw new UsageError(s"bad time \"$text\": $label $value is outside $min to $max")
    }
    value
  }

  def parseBoundary(text: String): Timestamp = {
    val found = BOUNDARY_PATTERN.findFirstMatchIn(text)
    if (found.isEmpty) {
      throw new UsageError(s"bad time \"$text\"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]")
    }
    val m = found.get
    val year = m.group(1).toInt
    val month = boundaryField(text, "month", m.group(2).toInt, 1, 12)
    Timestamp(
      year = year,
      month = month,
      day = boundaryField(text, "day", m.group(3).toInt, 1, daysInMonth(year, month)),
      hour = boundaryField(text, "hour", Option(m.group(4)).getOrElse("0").toInt, 0, 23),
      minute = boundaryField(text, "minute", Option(m.group(5)).getOrElse("0").toInt, 0, 59),
      second = boundaryField(text, "second", Option(m.group(6)).getOrElse("0").toInt, 0, 59),
    )
  }

  def timestampKey(timestamp: Timestamp): Long = {
    val date = timestamp.year * 10000L + timestamp.month * 100 + timestamp.day
    val time = timestamp.hour * 10000L + timestamp.minute * 100 + timestamp.second
    date * 1000000 + time
  }

  def daysBeforeYear(year: Int): Long = {
    var days = 0L
    for (current <- MIN_YEAR until year) {
      days += (if (isLeapYear(current)) 366 else 365)
    }
    days
  }

  def daysBeforeMonth(year: Int, month: Int): Long = {
    var days = 0L
    for (current <- 1 until month) {
      days += daysInMonth(year, current)
    }
    days
  }

  def toEpochSeconds(timestamp: Timestamp): Long = {
    val days =
      daysBeforeYear(timestamp.year) +
        daysBeforeMonth(timestamp.year, timestamp.month) +
        (timestamp.day - 1)
    days * 86400 + timestamp.hour * 3600 + timestamp.minute * 60 + timestamp.second
  }

  val WEEKDAYS: Seq[String] = Seq("Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed")

  def weekdayName(timestamp: Timestamp): String = {
    val days = math.floorDiv(toEpochSeconds(timestamp), 86400L)
    WEEKDAYS((days % 7).toInt)
  }

  def compareTimestamps(a: Timestamp, b: Timestamp): Long = timestampKey(a) - timestampKey(b)

  def pad(value: Int, width: Int): String = value.toString.reverse.padTo(width, '0').reverse

  def bucketLabel(timestamp: Timestamp, bucket: String): String = {
    val month = s"${pad(timestamp.year, 4)}-${pad(timestamp.month, 2)}"
    val day = s"$month-${pad(timestamp.day, 2)}"
    val hour = s"$day ${pad(timestamp.hour, 2)}:00"
    if (bucket == "month") {
      return month
    }
    if (bucket == "day") {
      return day
    }
    if (bucket == "hour") {
      return hour
    }
    s"$day ${pad(timestamp.hour, 2)}:${pad(timestamp.minute, 2)}"
  }
}
