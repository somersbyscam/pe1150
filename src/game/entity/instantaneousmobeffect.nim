import api

proc destruct(self: InstantaneousMobEffect) {.impl: "instantaneousmobeffect_destruct".} =
  discard

proc isInstantaneous(self: InstantaneousMobEffect): bool {.impl: "instantaneousmobeffect_isInstantaneous".} =
  true

proc isDurationEffectTick(self: InstantaneousMobEffect, duration: int32, amplifier: int32): bool {.impl: "instantaneousmobeffect_isDurationEffectTick".} =
  duration > 0
