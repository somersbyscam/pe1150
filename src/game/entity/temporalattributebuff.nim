import api

proc hashName(s: string): uint32 =
  const m = 0x5bd1e995'u32
  var h = 0xc70f6907'u32 xor uint32(s.len)
  var i = 0
  var left = s.len
  while left >= 4:
    var k = uint32(uint8(s[i])) or (uint32(uint8(s[i + 1])) shl 8) or
            (uint32(uint8(s[i + 2])) shl 16) or (uint32(uint8(s[i + 3])) shl 24)
    k = k * m
    k = k xor (k shr 24)
    k = k * m
    h = (h * m) xor k
    i += 4
    left -= 4
  if left == 3:
    h = h xor (uint32(uint8(s[i + 2])) shl 16)
  if left >= 2:
    h = h xor (uint32(uint8(s[i + 1])) shl 8)
  if left >= 1:
    h = h xor uint32(uint8(s[i]))
    h = h * m
  h = h xor (h shr 13)
  h = h * m
  h xor (h shr 15)

proc destruct(self: TemporalAttributeBuff) {.impl: "TemporalAttributeBuff_destruct".} =
  self.valueAmplifier = nil
  self.durationAmplifier = nil

proc construct(self: TemporalAttributeBuff, amount: float32, duration: int32, kind: AttributeBuffType, serializable: bool, name: string) {.impl: "temporalattributebuff_construct".} =
  construct(AttributeBuff(self), amount / float32(duration), 2, kind)
  self.duration = duration
  self.lifeTimer = -1
  self.baseAmount = amount
  self.serializable = serializable
  self.id = hashName(name)

proc shouldBuff(self: TemporalAttributeBuff): bool {.impl: "temporalattributebuff_shouldBuff".} =
  let complete = self.isComplete()
  if self.durationAmplifier == nil:
    return not complete
  if complete:
    return false
  self.durationAmplifier.shouldBuff(self.duration - self.lifeTimer, self.amplification)

proc isComplete(self: TemporalAttributeBuff): bool {.impl: "temporalattributebuff_isComplete".} =
  self.duration <= self.lifeTimer

proc getDuration(self: TemporalAttributeBuff): int32 {.impl: "temporalattributebuff_getDuration".} =
  self.duration

proc getLifeTimer(self: TemporalAttributeBuff): int32 {.impl: "temporalattributebuff_getLifeTimer".} =
  self.lifeTimer

proc getBaseAmount(self: TemporalAttributeBuff): float32 {.impl: "temporalattributebuff_getBaseAmount".} =
  self.baseAmount

proc serializationSetLifeTime(self: TemporalAttributeBuff, lifeTime: int32) {.impl: "temporalattributebuff_serializationSetLifeTime".} =
  self.lifeTimer = lifeTime

proc tick(self: TemporalAttributeBuff) {.impl: "temporalattributebuff_tick".} =
  inc self.lifeTimer

proc isInstantaneous(self: TemporalAttributeBuff): bool {.impl: "temporalattributebuff_isInstantaneous".} =
  false

proc isSerializable(self: TemporalAttributeBuff): bool {.impl: "temporalattributebuff_isSerializable".} =
  self.serializable

proc setDurationAmplifier(self: TemporalAttributeBuff, amplifier: Amplifier) {.impl: "temporalattributebuff_setDurationAmplifier".} =
  self.durationAmplifier = amplifier
  if self.durationAmplifier != nil:
    self.amount = self.baseAmount
