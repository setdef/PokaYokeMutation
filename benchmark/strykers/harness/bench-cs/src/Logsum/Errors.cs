namespace Logsum;

public sealed class LogParseException(string message) : Exception(message);

public sealed class UsageException(string message) : Exception(message);
