import api

proc initializeCrashLogWriter(T: typedesc[Logger]) {.impl: "logger_initializeCrashLogWriter".} =
  if not Logger.crashLogWriterReady:
    Logger.crashLogWriter = libcDlsym(cast[pointer](nbRtldDefault), "__android_log_buf_write")
    Logger.crashLogWriterReady = true

proc writeToCrashLog(T: typedesc[Logger], text: cstring) {.impl: "logger_writeToCrashLog".} =
  if Logger.crashLogWriter == nil:
    discard androidLogWrite(7, "google-breakpad", text)
  else:
    discard androidLogBufWrite(Logger.crashLogWriter, 4, 7, "google-breakpad", text)

proc write(T: typedesc[Logger], text: cstring, size: uint32) {.impl: "logger_write".} =
  discard androidLogWrite(5, "google-breakpad", text)
