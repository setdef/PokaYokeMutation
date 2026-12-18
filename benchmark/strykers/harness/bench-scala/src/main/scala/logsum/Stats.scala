package logsum

object Stats {
  def sum[T](values: Seq[T])(using numeric: Numeric[T]): T =
    values.foldLeft(numeric.zero)((total, value) => numeric.plus(total, value))

  def mean(values: Seq[Double]): Double = {
    if (values.isEmpty) {
      return 0
    }
    sum(values) / values.length
  }

  def sortedCopy(values: Seq[Double]): Seq[Double] = stableSort(values, (a, b) => a - b)

  // Sorts with a comparator that returns a number, as JavaScript's sort takes one. Scala's sortWith is stable.
  def stableSort[T, N](values: Seq[T], compare: (T, T) => N)(using numeric: Numeric[N]): Seq[T] =
    values.sortWith((a, b) => numeric.lt(compare(a, b), numeric.zero))

  def percentile(sorted: Seq[Double], percent: Double): Double = {
    if (sorted.isEmpty) {
      return 0
    }
    val rank = math.ceil((percent / 100) * sorted.length)
    val index = math.max(rank, 1) - 1
    sorted(index.toInt)
  }

  def latencyOf(values: Seq[Double]): Latency = {
    val sorted = sortedCopy(values)
    Latency(
      count = sorted.length,
      min = percentile(sorted, 0),
      mean = mean(sorted),
      p50 = percentile(sorted, 50),
      p90 = percentile(sorted, 90),
      p99 = percentile(sorted, 99),
      max = percentile(sorted, 100),
    )
  }
}
