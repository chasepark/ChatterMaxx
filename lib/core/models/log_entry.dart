enum LogLevel { info, brain, macro, redFlag, error }

class LogEntry {
  final LogLevel level;
  final String message;
  final DateTime atUtc;

  const LogEntry({
    required this.level,
    required this.message,
    required this.atUtc,
  });

  factory LogEntry.info(String message) {
    return LogEntry(level: LogLevel.info, message: message, atUtc: DateTime.now().toUtc());
  }

  factory LogEntry.brain(String message) {
    return LogEntry(level: LogLevel.brain, message: message, atUtc: DateTime.now().toUtc());
  }

  factory LogEntry.macro(String message) {
    return LogEntry(level: LogLevel.macro, message: message, atUtc: DateTime.now().toUtc());
  }

  factory LogEntry.redFlag(String message) {
    return LogEntry(level: LogLevel.redFlag, message: message, atUtc: DateTime.now().toUtc());
  }

  factory LogEntry.error(String message) {
    return LogEntry(level: LogLevel.error, message: message, atUtc: DateTime.now().toUtc());
  }
}
