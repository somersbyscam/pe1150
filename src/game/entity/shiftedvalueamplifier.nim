import api

proc construct(self: ShiftedValueAmplifier, base: int32, factor: float32) {.impl: "shiftedvalueamplifier_construct".} =
  self.base = base
  self.factor = factor

proc getAmount(self: ShiftedValueAmplifier, amplification: int32, scale: float32): float32 {.impl: "shiftedvalueamplifier_getAmount".} =
  let f = float32(self.base shl (amplification and 0x1f)) * scale + 0.5'f32
  var i = ftoi(f)
  if f < float32(i):
    i = i -% 1
  float32(i) * self.factor

proc destruct(self: ShiftedValueAmplifier) {.impl: "shiftedvalueamplifier_destruct".} =
  discard
