using System.Globalization;

namespace Logsum;

public static class Format
{
    // JavaScript's toFixed rounds an exact tie up, and .NET's "F" format rounds it to the even digit.
    // A tie is a number whose exact value times 2 * 10^digits is an odd integer. Only for a tie, the
    // code below adds 1 / (2 * 10^digits), so that "F" rounds it up.
    public static string ToFixed(double number, int digits)
    {
        var scale = 2 * Math.Pow(10, digits);
        var twice = number * scale;
        var tie = (Math.FusedMultiplyAdd(number, scale, -twice) == 0) & (twice % 2 == 1);
        return (number + Convert.ToInt32(tie) / scale).ToString("F" + digits, CultureInfo.InvariantCulture);
    }

    public static string FormatBytes(long bytes)
    {
        if (bytes < 1024)
        {
            return $"{bytes} B";
        }
        if (bytes < 1024 * 1024)
        {
            return $"{ToFixed(bytes / 1024.0, 1)} KiB";
        }
        if (bytes < 1024 * 1024 * 1024)
        {
            return $"{ToFixed(bytes / (1024.0 * 1024), 1)} MiB";
        }
        return $"{ToFixed(bytes / (1024.0 * 1024 * 1024), 1)} GiB";
    }

    public static string FormatPercent(long count, long total)
    {
        if (total == 0)
        {
            return "0.0%";
        }
        return $"{ToFixed(count * 100.0 / total, 1)}%";
    }

    public static string FormatSeconds(double seconds)
    {
        if (seconds < 1)
        {
            return $"{ToFixed(seconds * 1000, 0)} ms";
        }
        return $"{ToFixed(seconds, 2)} s";
    }

    public static string Bar(long count, long most, int width)
    {
        if (most == 0)
        {
            return "";
        }
        return new string('#', (int)Math.Round((double)count / most * width, MidpointRounding.AwayFromZero));
    }

    public static string FormatDuration(long totalSeconds)
    {
        var hours = totalSeconds / 3600;
        var minutes = totalSeconds % 3600 / 60;
        var seconds = totalSeconds % 60;
        if (hours > 0)
        {
            return $"{hours}h {minutes:D2}m {seconds:D2}s";
        }
        if (minutes > 0)
        {
            return $"{minutes}m {seconds:D2}s";
        }
        return $"{seconds}s";
    }

    public static string MarkdownCell(string text)
    {
        return text.Replace("|", "\\|");
    }

    public static string PadLeft(string text, int width)
    {
        return text.PadLeft(width);
    }

    public static string PadRight(string text, int width)
    {
        return text.PadRight(width);
    }

    public static string CsvField(string text)
    {
        if (text.IndexOfAny(['"', ',', '\n']) != -1)
        {
            return $"\"{text.Replace("\"", "\"\"")}\"";
        }
        return text;
    }
}
