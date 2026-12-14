import api

proc destruct(self: LeveldbPosixLogger) {.impl: "leveldbposixlogger_destruct".} =
  discard stdioFclose(self.file)
  LeveldbLogger_destruct(self)

proc logv(self: LeveldbPosixLogger, format: string, args: seq[FormatArg]) {.impl: "leveldbposixlogger_logv".} =
  let threadId = self.gettid()

  for iter in 0 ..< 2:
    let bufsize = if iter == 0: 500 else: 30000
    var sec, usec: int32
    if nbTimeOfDayHook.isNil:
      stubHit("gettimeofday")
    else:
      nbTimeOfDayHook(sec, usec)
    var t: LibcTm
    discard libcLocaltime(sec, t)
    var text = Util.format("%04d/%02d/%02d-%02d:%02d:%02d.%06d %llx ", [
      fmtArg(t.year + 1900), fmtArg(t.mon + 1), fmtArg(t.mday), fmtArg(t.hour), fmtArg(t.min), fmtArg(t.sec),
      fmtArg(usec), fmtArg(threadId)])
    var p = text.len
    if p < bufsize:
      let msg = Util.format(format, args)
      p += msg.len
      text.add msg
    if p >= bufsize:
      if iter == 0:
        continue
      p = bufsize - 1
    if text.len > p:
      text.setLen(p)
    if p == 0 or text[p - 1] != '\n':
      text.add '\n'
    discard stdioFwrite(addr text[0], 1, uint32(text.len), self.file)
    discard stdioFflush(self.file)
    break
