import api

proc construct(self: MultiplyValueAmplifier, factor: float32) {.impl: "multiplyvalueamplifier_construct".} =
  self.factor = factor

proc getAmount(self: MultiplyValueAmplifier, amplification: int32, scale: float32): float32 {.impl: "multiplyvalueamplifier_getAmount".} =
  float32(amplification + 1) * self.factor

proc destruct(self: MultiplyValueAmplifier) {.impl: "multiplyvalueamplifier_destruct".} =
  discard
