namespace Logsum.Tests;

public class StatsTests
{
    [Fact]
    public void SumAddsNumbers()
    {
        Assert.Equal(6.5, Stats.Sum(new[] { 1.0, 2, 3.5 }));
        Assert.Equal(0.0, Stats.Sum(Array.Empty<double>()));
    }

    [Fact]
    public void MeanAveragesNumbers()
    {
        Assert.Equal(3.0, Stats.Mean([1, 2, 6]));
    }

    [Fact]
    public void MeanReturns0ForNoNumbers()
    {
        Assert.Equal(0.0, Stats.Mean([]));
    }

    [Fact]
    public void SortedCopySortsNumericallyWithoutChangingTheOriginal()
    {
        double[] values = [10, 9, 100, 1];
        Assert.Equal([1, 9, 10, 100], Stats.SortedCopy(values));
        Assert.Equal([10, 9, 100, 1], values);
    }

    private static readonly double[] Ten = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

    [Fact]
    public void PercentileUsesTheNearestRank()
    {
        Assert.Equal(5.0, Stats.Percentile(Ten, 50));
        Assert.Equal(9.0, Stats.Percentile(Ten, 90));
        Assert.Equal(10.0, Stats.Percentile(Ten, 99));
        Assert.Equal(10.0, Stats.Percentile(Ten, 100));
        Assert.Equal(1.0, Stats.Percentile(Ten, 10));
        Assert.Equal(2.0, Stats.Percentile(Ten, 11));
    }

    [Fact]
    public void PercentileReturnsTheFirstValueFor0()
    {
        Assert.Equal(1.0, Stats.Percentile(Ten, 0));
    }

    [Fact]
    public void PercentileReturns0ForNoValues()
    {
        Assert.Equal(0.0, Stats.Percentile([], 50));
    }

    [Fact]
    public void LatencyOfDescribesASetOfTimes()
    {
        Assert.Equal(new Latency(4, 0.1, 0.25, 0.2, 0.4, 0.4, 0.4), Stats.LatencyOf([0.4, 0.1, 0.2, 0.3]));
    }

    [Fact]
    public void LatencyOfDescribesNoTimesAsZeros()
    {
        Assert.Equal(new Latency(0, 0, 0, 0, 0, 0, 0), Stats.LatencyOf([]));
    }
}
