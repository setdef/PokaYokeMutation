using System.Numerics;

namespace Logsum;

public static class Stats
{
    public static T Sum<T>(IEnumerable<T> values) where T : INumber<T>
    {
        return values.Aggregate(T.Zero, (total, value) => total + value);
    }

    public static double Mean(IReadOnlyList<double> values)
    {
        if (values.Count == 0)
        {
            return 0;
        }
        return Sum(values) / values.Count;
    }

    public static double[] SortedCopy(IReadOnlyList<double> values)
    {
        var copy = values.ToArray();
        Array.Sort(copy);
        return copy;
    }

    public static List<T> StableSort<T>(IEnumerable<T> values, Comparison<T> compare)
    {
        return values.OrderBy(value => value, Comparer<T>.Create(compare)).ToList();
    }

    public static double Percentile(IReadOnlyList<double> sorted, double percent)
    {
        if (sorted.Count == 0)
        {
            return 0;
        }
        var rank = Math.Ceiling(percent / 100 * sorted.Count);
        var index = Math.Max(rank, 1) - 1;
        return sorted[(int)index];
    }

    public static Latency LatencyOf(IReadOnlyList<double> values)
    {
        var sorted = SortedCopy(values);
        return new Latency(
            sorted.Length,
            Percentile(sorted, 0),
            Mean(sorted),
            Percentile(sorted, 50),
            Percentile(sorted, 90),
            Percentile(sorted, 99),
            Percentile(sorted, 100));
    }
}
