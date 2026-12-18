package logsum

object Options {
  val SECTIONS: Seq[String] = Seq(
    "status", "class", "method", "path", "host", "agent", "hour",
    "latency", "slow", "large", "errors", "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
  )
  val FORMATS: Seq[String] = Seq("text", "json", "csv", "markdown")
  val DEFAULT_TOP = 10

  def needValue(name: String, value: Option[String]): String = {
    if (value.isEmpty) {
      throw new UsageError(s"$name needs a value")
    }
    value.get
  }

  def parseWholeNumber(name: String, text: String, least: Int): Int = {
    val number = text.strip.toDoubleOption
    if (text.strip == "" || number.isEmpty || number.get.isInfinite || number.get != math.floor(number.get) || number.get < least) {
      throw new UsageError(s"$name must be a whole number of at least $least, not \"$text\"")
    }
    number.get.toInt
  }

  def parseTop(text: String): Int = parseWholeNumber("--top", text, 1)

  def parseSections(text: String): Seq[String] = {
    val names = text.split(",", -1).toSeq
    for (name <- names) {
      if (!SECTIONS.contains(name)) {
        throw new UsageError(s"unknown section \"$name\"; choose from ${SECTIONS.mkString(", ")}")
      }
    }
    names
  }

  def parseChoice(name: String, text: String, choices: Seq[String]): String = {
    if (!choices.contains(text)) {
      throw new UsageError(s"$name must be one of ${choices.mkString(", ")}, not \"$text\"")
    }
    text
  }

  def defaultOptions(): Settings =
    Settings(
      file = "",
      sections = SECTIONS,
      top = DEFAULT_TOP,
      help = false,
      format = "text",
      bucket = "hour",
      methods = Seq.empty,
      statuses = Seq.empty,
      hosts = Seq.empty,
      pathPrefix = "",
      minSeconds = 0,
      normalize = false,
      noBots = false,
      depth = 0,
      minCount = 1,
      since = "",
      until = "",
    )

  val VALUE_OPTIONS: Seq[String] = Seq(
    "--top", "-n", "--sections", "-s", "--format", "-f", "--bucket", "-b",
    "--method", "--status", "--host", "--slower-than", "--depth", "--min-count", "--path-prefix", "--since", "--until",
  )

  def applyValueOption(options: Settings, name: String, value: String): Unit = {
    name match {
      case "--top" | "-n" =>
        options.top = parseTop(value)
      case "--sections" | "-s" =>
        options.sections = parseSections(value)
      case "--format" | "-f" =>
        options.format = parseChoice("--format", value, FORMATS)
      case "--bucket" | "-b" =>
        options.bucket = parseChoice("--bucket", value, Timestamps.BUCKETS)
      case "--method" =>
        options.methods = Filters.parseMethodList(value)
      case "--status" =>
        options.statuses = Filters.parseStatusList(value)
      case "--host" =>
        options.hosts = Filters.parseHostList(value)
      case "--slower-than" =>
        options.minSeconds = Filters.parseMinSeconds(value)
      case "--depth" =>
        options.depth = parseWholeNumber("--depth", value, 0)
      case "--min-count" =>
        options.minCount = parseWholeNumber("--min-count", value, 1)
      case "--path-prefix" =>
        options.pathPrefix = value
      case "--since" =>
        options.since = value
      case "--until" =>
        options.until = value
      case _ =>
        throw new UsageError(s"unknown option \"$name\"")
    }
  }

  def applyArgument(options: Settings, argv: Seq[String], index: Int): Int = {
    val argument = argv(index)
    if (argument == "--help" || argument == "-h") {
      options.help = true
      return 1
    }
    if (argument == "--no-bots") {
      options.noBots = true
      return 1
    }
    if (argument == "--normalize") {
      options.normalize = true
      return 1
    }
    if (VALUE_OPTIONS.contains(argument)) {
      applyValueOption(options, argument, needValue(argument, argv.lift(index + 1)))
      return 2
    }
    if (argument.startsWith("-")) {
      throw new UsageError(s"unknown option \"$argument\"")
    }
    if (options.file != "") {
      throw new UsageError("only one file may be given")
    }
    options.file = argument
    1
  }

  def parseOptions(argv: Seq[String]): Settings = {
    val options = defaultOptions()
    var index = 0
    while (index < argv.length) {
      index += applyArgument(options, argv, index)
    }
    if (!options.help && options.file == "") {
      throw new UsageError("no file given")
    }
    options
  }

  def usage(): String =
    Seq(
      "Usage: logsum [options] FILE",
      "",
      "Options:",
      s"  -s, --sections LIST   sections to print: ${SECTIONS.mkString(", ")} (default: all)",
      s"  -n, --top N           rows per section (default: $DEFAULT_TOP)",
      s"  -f, --format NAME     ${FORMATS.mkString(", ")} (default: text)",
      s"  -b, --bucket NAME     time bucket for the hour section: ${Timestamps.BUCKETS.mkString(", ")} (default: hour)",
      "      --method LIST     keep only these methods, such as GET,POST",
      "      --status LIST     keep only these statuses, such as 404 or 5xx",
      "      --host LIST       keep only these hosts",
      "      --slower-than S   keep only requests that took at least S seconds",
      "      --depth N         group paths by their first N segments (default: 0, all)",
      "      --min-count N     hide rows with fewer than N requests (default: 1)",
      "      --no-bots         drop requests from crawlers and spiders",
      "      --normalize       group paths such as /users/42 as /users/:id",
      "      --path-prefix P   keep only paths that start with P",
      "      --since TIME      keep requests at or after TIME (YYYY-MM-DD[THH:MM[:SS]])",
      "      --until TIME      keep requests before TIME",
      "  -h, --help            print this help",
    ).mkString("\n")
}
