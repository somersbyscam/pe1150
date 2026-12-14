import api

proc destruct(self: var ProfilerLite) {.impl: "profilerlite_destruct".} =
  discard

proc construct(self: var ProfilerLite) {.impl: "profilerlite_construct".} =
  self.logPath = ""
  self.unk4b0 = 1.7976931348623157e308
  self.benchmarkModeDone = false
  self.unk4b9 = false
  self.unk4bc = 0

proc init(self: var ProfilerLite, path: string) {.impl: "profilerlite_init".} =
  let now = getTimeS()
  self.startTime = now
  self.lastTime = now
  self.nextLogTime = 2.0 + now
  self.unk4a8 = now
  for scope in self.scopes.mitems:
    scope = ProfilerLiteScopeStats()
  self.logPath = path & "/Perf_Log.csv"
  self.createLog(self.logPath, cast[pointer](addr self.logStream))
  let header = "Time,FPS(ms),SIMTICKS,Tick Avg(ms),Tick Max(ms),BeginFrame Avg(ms),BeginFrame Max(ms),Input Avg(ms),Input Max(ms),Render Avg(ms),Render Max(ms),EndFrame Avg(ms),EndFrame Max(ms),Outside Tick/Render/Endframe,Unaccounted\n"
  if self.logStream != nil:
    discard stdioFwrite(cstring(header), 1, uint32(cstring(header).len), self.logStream)
    discard stdioFflush(self.logStream)

proc reset(self: var ProfilerLite) {.impl: "profilerlite_reset".} =
  for scope in self.scopes.mitems:
    scope = ProfilerLiteScopeStats()

proc createLog(self: var ProfilerLite, path: string, stream: pointer) {.impl: "profilerlite_createLog".} =
  let file = cast[ptr ptr SFILE](stream)
  if file[] == nil:
    var parts = McFile.splitPath(path)
    if parts.len > 0:
      parts.setLen(parts.len - 1)
    let folder = if parts.len > 0: parts[^1] else: ""
    if not McFile.folderExists(folder):
      discard McFile.createFolder(folder)
    file[] = stdioFopen(path, "w")

proc logToFile(self: var ProfilerLite, text: string, stream: pointer) {.impl: "profilerlite_logToFile".} =
  let file = cast[ptr ptr SFILE](stream)
  if file[] != nil:
    discard stdioFwrite(cstring(text), 1, uint32(cstring(text).len), file[])
    discard stdioFflush(file[])

proc shutdown(self: var ProfilerLite) {.impl: "profilerlite_shutdown".} =
  if self.logStream != nil:
    discard stdioFflush(self.logStream)
    discard stdioFclose(self.logStream)
    self.logStream = nil
  if self.logStream2 != nil:
    discard stdioFflush(self.logStream2)
    discard stdioFclose(self.logStream2)
    self.logStream2 = nil

proc closeLog(self: var ProfilerLite, stream: pointer) {.impl: "profilerlite_closeLog".} =
  let file = cast[ptr ptr SFILE](stream)
  if file[] != nil:
    discard stdioFflush(file[])
    discard stdioFclose(file[])
    file[] = nil

proc isBenchmarkModeDone(self: ProfilerLite): bool {.impl: "profilerlite_isBenchmarkModeDone".} =
  self.benchmarkModeDone

proc tick(self: var ProfilerLite, a0: bool, a1: bool, a2: int32): bool {.impl: "profilerlite_tick".} =
  let now = getTimeS()
  var nextLog = self.nextLogTime
  if not (now > nextLog):
    result = false
  else:
    let fps = float32(self.scopes[11].count) * 0.5'f32
    self.unk4c0 = fps
    let tickCount = self.scopes[1].count
    var tickAverage = 0'f32
    if tickCount != 0:
      tickAverage = float32((self.scopes[1].frameTotal * 1000.0) / float64(tickCount))
    self.tickAverage = tickAverage
    var beginAverage = 0'f32
    if self.scopes[10].count != 0:
      beginAverage = float32((self.scopes[10].frameTotal * 1000.0) / float64(self.scopes[10].count))
    self.beginFrameAverage = beginAverage
    var inputAverage = 0'f32
    if self.scopes[20].count != 0:
      inputAverage = float32((self.scopes[20].frameTotal * 1000.0) / float64(self.scopes[20].count))
    self.inputAverage = inputAverage
    var renderAverage = 0'f32
    if self.scopes[11].count != 0:
      renderAverage = float32((self.scopes[11].frameTotal * 1000.0) / float64(self.scopes[11].count))
    let sinceReset = now - self.unk4a8
    let elapsed = if sinceReset > 0.0001: sinceReset else: 0.0001
    self.renderAverage = renderAverage
    var endAverage = 0'f32
    if self.scopes[21].count != 0:
      endAverage = float32((1000.0 * self.scopes[21].frameTotal) / float64(self.scopes[21].count))
    self.endFrameAverage = endAverage
    let inverse = 1.0 / elapsed
    let outside = float32((100.0 * inverse) * (((self.scopes[0].frameTotal - self.scopes[1].frameTotal) -
      self.scopes[11].frameTotal) - self.scopes[21].frameTotal))
    self.outsideShare = outside
    let unaccounted = float32((1.0 - inverse * self.scopes[0].frameTotal) * 100.0)
    self.unaccountedShare = unaccounted
    if a1:
      var text = Util.format("FPS(%s): %.1f, SIMTICKS: %.1f, Tick:%.1fms/%.1fms, BeginFrame: %.1fms/%.1fms, Input:%.1fms/%.1fms, Render:%.1fms/%.1fms, EndFrame:%.1fms/%.1fms, Outside Tick/Render/Endframe: %.1f%%, Unaccounted %.1f%%\n",
        [fmtArg(if a0: "vsynced" else: "unlocked"), fmtArg(float64(fps)), fmtArg(float64(float32(tickCount)) * 0.5),
         fmtArg(float64(tickAverage)), fmtArg(self.scopes[1].max * 1000.0), fmtArg(float64(beginAverage)),
         fmtArg(self.scopes[10].max * 1000.0), fmtArg(float64(inputAverage)), fmtArg(self.scopes[20].max * 1000.0),
         fmtArg(float64(renderAverage)), fmtArg(self.scopes[11].max * 1000.0), fmtArg(float64(endAverage)),
         fmtArg(self.scopes[21].max * 1000.0), fmtArg(float64(outside)), fmtArg(float64(unaccounted))])
      let csv = Util.format("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f%%,%.2f%%\n",
        [fmtArg(now - self.lastTime), fmtArg(float64(self.unk4c0)), fmtArg(float64(float32(self.scopes[1].count)) * 0.5),
         fmtArg(float64(self.tickAverage)), fmtArg(self.scopes[1].max * 1000.0), fmtArg(float64(self.beginFrameAverage)),
         fmtArg(self.scopes[10].max * 1000.0), fmtArg(float64(self.inputAverage)), fmtArg(self.scopes[20].max * 1000.0),
         fmtArg(float64(self.renderAverage)), fmtArg(self.scopes[11].max * 1000.0), fmtArg(float64(self.endFrameAverage)),
         fmtArg(self.scopes[21].max * 1000.0), fmtArg(float64(self.outsideShare)), fmtArg(float64(self.unaccountedShare))])
      if self.logStream != nil:
        discard stdioFwrite(cstring(csv), 1, uint32(cstring(csv).len), self.logStream)
        discard stdioFflush(self.logStream)
      for index in 0 ..< 24:
        let stat = self.scopes[index]
        if stat.count > 0:
          let hits = if index >= 1 and index <= 8: self.scopes[1].count else: self.scopes[0].count
          if hits != 0:
            if stat.frameTotal <= 0.0:
              text.add Util.format("%s: %d hits\n", [fmtArg(ProfilerLite.scopeNames[index]), fmtArg(stat.count div hits)])
            else:
              text.add Util.format("%s: %.3f/%.3fms", [fmtArg(ProfilerLite.scopeNames[index]),
                fmtArg((stat.frameTotal * 1000.0) / float64(hits)), fmtArg(stat.max * 1000.0)])
              if zfNe(stat.frameTotal, stat.total):
                text.add Util.format(" (excl: %.3fms)", [fmtArg((stat.total * 1000.0) / float64(hits))])
              if stat.count != hits:
                text.add Util.format(" (%d hits)", [fmtArg(stat.count div hits)])
              text.add "\n"
      discard androidLogPrint(2, "MinecraftPE", "%s", cstring(text))
      nextLog = self.nextLogTime
    for scope in self.scopes.mitems:
      scope = ProfilerLiteScopeStats()
    nextLog = nextLog + 2.0
    self.nextLogTime = nextLog
    self.unk4a8 = now
    result = true
    if nextLog < now:
      self.nextLogTime = 2.0 + now
  if not self.unk4b9:
    self.unk4b0 = float64(a2) + now
    self.unk4b9 = true
  if a2 != 0 and not self.benchmarkModeDone and self.unk4b0 < now:
    self.benchmarkModeDone = true

proc endScope(self: var ProfilerLite, scope: ProfilerLiteScope, time: float64, frameTime: float64) {.impl: "profilerlite_endScope".} =
  let i = int32(scope)
  if i < 0 or i >= 24:
    return
  inc self.scopes[i].count
  self.scopes[i].total = time + self.scopes[i].total
  self.scopes[i].frameTotal = frameTime + self.scopes[i].frameTotal
  if not (self.scopes[i].max >= frameTime):
    self.scopes[i].max = frameTime
