import api
import aitypes
import gamemath

proc canUse(self: SquidIdleGoal): bool {.impl: "squididlegoal_canUse".} =
  self.squid.isInWater()

proc canContinueToUse(self: SquidIdleGoal): bool {.impl: "squididlegoal_canContinueToUse".} =
  self.canUse()

proc start(self: SquidIdleGoal) {.impl: "squididlegoal_start".} =
  self.unkc = 200

proc stop(self: SquidIdleGoal) {.impl: "squididlegoal_stop".} =
  discard

proc tick(self: SquidIdleGoal) {.impl: "squididlegoal_tick".} =
  var top: int16
  var low: float32
  var high: float32
  self.squid.getWaterHeights(top, low, high)
  let old = self.unkc
  self.unkc = old + 1
  let squid = self.squid

  if (high < squid.pos.y and not (0.0'f32 >= squid.ty)) or 199 < old:
    self.unkc = 0
    let r1 = nextFloat01(squid.random)
    discard squid.random.genrand_int32()
    let r3 = nextFloat01(squid.random)
    var x = r1 + -0.5'f32
    var z = r3 + -0.5'f32
    let r4 = nextFloat01(self.squid.random)
    var y = ((low - self.squid.pos.y) + (high - low) * r4) * 0.1'f32
    let len = sqrt(y * y + x * x + z * z)
    if 0.0'f32 < len:
      let inv = 0.5'f32 / len
      x = x * inv
      y = y * inv
      z = z * inv
    self.squid.tx = x * 0.05'f32
    self.squid.ty = y * 0.05'f32
    self.squid.tz = z * 0.05'f32

proc appendDebugInfo(self: SquidIdleGoal, info: var string) {.impl: "squididlegoal_appendDebugInfo".} =
  info.add "SquidIdle"

proc destruct(self: SquidIdleGoal) {.impl: "squididlegoal_destruct".} =
  Goal_destruct(self)
