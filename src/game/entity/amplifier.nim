import api

proc getAmount(self: Amplifier, amplification: int32, scale: float32): float32 {.impl: "amplifier_getAmount".} =
  0

proc shouldBuff(self: Amplifier, time: int32, amplification: int32): bool {.impl: "amplifier_shouldBuff".} =
  true

proc getTickInterval(self: Amplifier, amplification: int32): int32 {.impl: "amplifier_getTickInterval".} =
  1

proc destruct(self: Amplifier) {.impl: "amplifier_destruct".} =
  discard
