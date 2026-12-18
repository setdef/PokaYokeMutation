namespace Logsum;

public static class Program
{
    public static int Main(string[] args)
    {
        return Cli.Run(args, Cli.RealStreams());
    }
}
