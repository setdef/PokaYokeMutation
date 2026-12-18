package logsum

import org.scalatest.funspec.AnyFunSpec
import Stats.*

class StatsSpec extends AnyFunSpec {
  describe("sum") {
    it("adds numbers") {
      assert(sum(Seq(1, 2, 3.5)) == 6.5)
      assert(sum(Seq.empty[Double]) == 0)
    }
  }

  describe("mean") {
    it("averages numbers") {
      assert(mean(Seq(1, 2, 6)) == 3)
    }

    it("returns 0 for no numbers") {
      assert(mean(Seq.empty) == 0)
    }
  }

  describe("sortedCopy") {
    it("sorts numerically without changing the original") {
      val values = Seq[Double](10, 9, 100, 1)
      assert(sortedCopy(values) == Seq(1, 9, 10, 100))
      assert(values == Seq(10, 9, 100, 1))
    }
  }

  describe("percentile") {
    val sorted = Seq[Double](1, 2, 3, 4, 5, 6, 7, 8, 9, 10)

    it("uses the nearest rank") {
      assert(percentile(sorted, 50) == 5)
      assert(percentile(sorted, 90) == 9)
      assert(percentile(sorted, 99) == 10)
      assert(percentile(sorted, 100) == 10)
      assert(percentile(sorted, 10) == 1)
      assert(percentile(sorted, 11) == 2)
    }

    it("returns the first value for 0") {
      assert(percentile(sorted, 0) == 1)
    }

    it("returns 0 for no values") {
      assert(percentile(Seq.empty, 50) == 0)
    }
  }

  describe("latencyOf") {
    it("describes a set of times") {
      assert(latencyOf(Seq(0.4, 0.1, 0.2, 0.3)) == Latency(
        count = 4,
        min = 0.1,
        mean = 0.25,
        p50 = 0.2,
        p90 = 0.4,
        p99 = 0.4,
        max = 0.4,
      ))
    }

    it("describes no times as zeros") {
      assert(latencyOf(Seq.empty) == Latency(count = 0, min = 0, mean = 0, p50 = 0, p90 = 0, p99 = 0, max = 0))
    }
  }
}
