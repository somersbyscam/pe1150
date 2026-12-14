import api

proc destruct(self: NullLogger) {.impl: "nulllogger_destruct".} =
  discard

proc logv(self: NullLogger, format: string, args: seq[FormatArg]) {.impl: "nulllogger_logv".} =
  discard
