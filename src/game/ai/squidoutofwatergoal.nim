import api
import aitypes

proc canUse(self: SquidOutOfWaterGoal): bool {.impl: "squidoutofwatergoal_canUse".} =
  not self.squid.isInWater()

proc canContinueToUse(self: SquidOutOfWaterGoal): bool {.impl: "squidoutofwatergoal_canContinueToUse".} =
  not self.squid.isInWater()

proc start(self: SquidOutOfWaterGoal) {.impl: "squidoutofwatergoal_start".} =
  let r1 = nextFloat01(self.squid.random)
  let a = (Math.mSinScale + Math.mSinScale) * Math.PI * r1
  let x = Math.mSin[ftoi(16384.0'f32 + a) and 0xffff] * 0.2'f32
  discard self.squid.random.genrand_int32()
  let s = Math.mSin[ftoi(a) and 0xffff]
  self.squid.tx = x
  self.squid.ty = 0
  self.squid.tz = 0.2'f32 * s

proc stop(self: SquidOutOfWaterGoal) {.impl: "squidoutofwatergoal_stop".} =
  discard

proc tick(self: SquidOutOfWaterGoal) {.impl: "squidoutofwatergoal_tick".} =
  discard

proc appendDebugInfo(self: SquidOutOfWaterGoal, info: var string) {.impl: "squidoutofwatergoal_appendDebugInfo".} =
  info.add "SquidOutOfWater"

proc destruct(self: SquidOutOfWaterGoal) {.impl: "squidoutofwatergoal_destruct".} =
  Goal_destruct(self)
