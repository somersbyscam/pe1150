import api

proc construct(self: var DevConsoleLogger, filePathManager: ptr FilePathManager) {.impl: "devconsolelogger_construct".} =
  self.filePathManager = filePathManager
  self.unk1b4 = ""
  self.unk1b4 = "Dev_Console_Log" & AppPlatform.singleton().getFileTimestamp(libcTime()) & ".txt"

proc logMessage(T: typedesc[DevConsoleLogger], message: string) {.impl: "devconsolelogger_logMessage".} =
  discard

proc update(T: typedesc[DevConsoleLogger]) {.impl: "devconsolelogger_update".} =
  discard

proc terminate(T: typedesc[DevConsoleLogger]) {.impl: "devconsolelogger_terminate".} =
  discard

proc createLog(T: typedesc[DevConsoleLogger]) {.impl: "devconsolelogger_createLog".} =
  discard

proc flush(T: typedesc[DevConsoleLogger]) {.impl: "devconsolelogger_flush".} =
  discard

proc closeLog(self: var DevConsoleLogger) {.impl: "devconsolelogger_closeLog".} =
  discard
