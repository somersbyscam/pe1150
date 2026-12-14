import api
import aitypes
import gamemath

proc canUse(self: SquidDiveGoal): bool {.impl: "squiddivegoal_canUse".} =
  if self.squid.isInWater():
    return false
  var p = initBlockPos(self.squid.getPos())
  p.y = p.y - 1
  not self.squid.getRegion().isSolidBlockingBlock(p)

proc canContinueToUse(self: SquidDiveGoal): bool {.impl: "squiddivegoal_canContinueToUse".} =
  self.canUse()

proc start(self: SquidDiveGoal) {.impl: "squiddivegoal_start".} =
  var x = nextFloat01(self.squid.random) + -0.5'f32
  var z = nextFloat01(self.squid.random) + -0.5'f32
  let len = sqrt(z * z + (x * x + 1.0'f32))
  var y: float32
  if 9.999999747378752e-05'f32 <= len:
    let inv = 1.0'f32 / len
    x = x * inv
    z = z * inv
    y = -inv
  else:
    x = Vec3.ZERO.x
    y = Vec3.ZERO.y
    z = Vec3.ZERO.z
  self.squid.tx = x * 0.025'f32
  self.squid.ty = y * 0.025'f32
  self.squid.tz = z * 0.025'f32

proc stop(self: SquidDiveGoal) {.impl: "squiddivegoal_stop".} =
  discard

proc tick(self: SquidDiveGoal) {.impl: "squiddivegoal_tick".} =
  discard

proc appendDebugInfo(self: SquidDiveGoal, info: var string) {.impl: "squiddivegoal_appendDebugInfo".} =
  info.add "SquidDive"

proc destruct(self: SquidDiveGoal) {.impl: "squiddivegoal_destruct".} =
  Goal_destruct(self)
