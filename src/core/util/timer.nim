import api

func trunc32(v: float32): int32 =
  if v >= -2147483648'f32 and v < 2147483648'f32: ftoi(v) else: int32.low

const msToSeconds = 0.0010000000474974513'f32

proc syncClock(self: var Timer, ms: int32) =
  var sinceLast = ms -% self.lastMs
  if 1000 < sinceLast:
    let sinceSys = ms -% self.lastMsSysTime
    var den = 1'f32
    if sinceSys == 0:
      sinceLast = 1
    else:
      den = float32(sinceSys)
    self.adjustTime = (float32(sinceLast) / den - self.adjustTime) * 0.20000000298023224'f32 + self.adjustTime
    self.lastMs = ms
    self.lastMsSysTime = ms
  if sinceLast < 0:
    self.lastMs = ms
    self.lastMsSysTime = ms

proc frameStep(self: var Timer, ms: int32): float32 =
  let now = float32(ms) * msToSeconds
  let raw = (now - self.lastTime) * self.adjustTime
  self.lastTime = now
  var v = if 0'f32 > raw: 0'f32 else: raw
  if not (v < 1'f32):
    v = 1'f32
  self.ticksPerSecond * self.timeScale * v + self.passedTime

proc construct(self: var Timer, ticksPerSecond: float32) {.impl: "timer_construct".} =
  self.ticksPerSecond = ticksPerSecond
  self.ticks = 0
  self.alpha = 0'f32
  self.timeScale = 1'f32
  self.passedTime = 0'f32
  self.adjustTime = 1'f32
  self.steppingTick = -1
  let ms = getTimeMs()
  self.lastMs = ms
  self.lastMsSysTime = ms
  self.lastTime = float32(ms) * msToSeconds

proc getTicks(self: Timer): int32 {.impl: "timer_getTicks".} =
  self.ticks

proc getAlpha(self: Timer): float32 {.impl: "timer_getAlpha".} =
  self.alpha

proc getTimeScale(self: Timer): float32 {.impl: "timer_getTimeScale".} =
  self.timeScale

proc getTime(self: Timer): float32 {.impl: "timer_getTime".} =
  self.lastTime

proc setTimeScale(self: var Timer, scale: float32) {.impl: "timer_setTimeScale".} =
  self.timeScale = if 10'f32 < scale: 10'f32 else: maxss(0'f32, scale)

proc advanceTime(self: var Timer) {.impl: "timer_advanceTime".} =
  if self.steppingTick < 0:
    let ms = getTimeMs()
    self.syncClock(ms)
    let sum = self.frameStep(ms)
    self.ticks = trunc32(sum)
    let frac = sum - float32(self.ticks)
    self.passedTime = frac
    if 10 < self.ticks:
      self.ticks = 10
    self.alpha = frac
  elif self.steppingTick == 0:
    self.ticks = 0
    self.alpha = 0'f32
  else:
    self.ticks = 1
    self.steppingTick = self.steppingTick - 1

proc stepping(self: Timer): bool {.impl: "timer_stepping".} =
  self.steppingTick > -1

proc advanceTimeQuickly(self: var Timer) {.impl: "timer_advanceTimeQuickly".} =
  let step = 10'f32 / self.ticksPerSecond
  let sum = self.ticksPerSecond * self.timeScale * step + self.passedTime
  self.ticks = trunc32(sum)
  let frac = sum - float32(self.ticks)
  self.passedTime = frac
  self.alpha = frac
  let ms = getTimeMs()
  self.lastMs = ms
  self.lastMsSysTime = ms

proc skipTime(self: var Timer) {.impl: "timer_skipTime".} =
  let ms = getTimeMs()
  self.syncClock(ms)
  self.passedTime = self.frameStep(ms)
  self.ticks = 0

proc stepTick(self: var Timer, tick: int32) {.impl: "timer_stepTick".} =
  self.steppingTick = tick
  if tick < 0:
    let ms = getTimeMs()
    self.lastMs = ms
    self.lastMsSysTime = ms
    self.lastTime = float32(ms) * msToSeconds
    self.passedTime = 0'f32
    self.timeScale = 1'f32

proc resetTimePassed(self: var Timer) {.impl: "timer_resetTimePassed".} =
  let ms = getTimeMs()
  self.lastMs = ms
  self.lastMsSysTime = ms
  self.lastTime = float32(ms) * msToSeconds
  self.passedTime = 0'f32
