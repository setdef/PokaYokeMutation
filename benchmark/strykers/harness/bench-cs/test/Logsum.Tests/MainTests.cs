namespace Logsum.Tests;

public class MainTests
{
    private static (int Status, string Out, string Err) RunMain(params string[] argv)
    {
        var originalOut = Console.Out;
        var originalErr = Console.Error;
        var stdout = new StringWriter();
        var stderr = new StringWriter();
        Console.SetOut(stdout);
        Console.SetError(stderr);
        try
        {
            return (Program.Main(argv), stdout.ToString(), stderr.ToString());
        }
        finally
        {
            Console.SetOut(originalOut);
            Console.SetError(originalErr);
        }
    }

    [Fact]
    public void RunsTheProgramOnTheArgumentsAndReturnsTheExitCode()
    {
        var result = RunMain("--help");
        Assert.Contains("Usage: logsum", result.Out);
        Assert.Equal(0, result.Status);
    }

    [Fact]
    public void ReturnsAFailingExitCode()
    {
        var result = RunMain();
        Assert.Contains("no file given", result.Err);
        Assert.Equal(2, result.Status);
    }
}
