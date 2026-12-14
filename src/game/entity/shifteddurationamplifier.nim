import api

proc construct(self: ShiftedDurationAmplifier, interval: int32) {.impl: "shifteddurationamplifier_construct".} =
  self.interval = interval

proc shouldBuff(self: ShiftedDurationAmplifier, time: int32, amplification: int32): bool {.impl: "shifteddurationamplifier_shouldBuff".} =
  let interval = self.getTickInterval(amplification)
  interval < 1 or time mod interval == 0

proc getTickInterval(self: ShiftedDurationAmplifier, amplification: int32): int32 {.impl: "shifteddurationamplifier_getTickInterval".} =
  max(1'i32, self.interval shr (amplification and 0x1f))

proc destruct(self: ShiftedDurationAmplifier) {.impl: "shifteddurationamplifier_destruct".} =
  discard
