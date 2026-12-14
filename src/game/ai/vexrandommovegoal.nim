import gamemath
import api
import aitypes

proc construct(self: VexRandomMoveGoal, mob: Mob) {.impl: "vexrandommovegoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(3)

proc canUse(self: VexRandomMoveGoal): bool {.impl: "vexrandommovegoal_canUse".} =
  if self.mob.getMoveControl().hasWanted():
    return false
  self.mob.random.genrand_int32() mod 7'u32 == 0

proc canContinueToUse(self: VexRandomMoveGoal): bool {.impl: "vexrandommovegoal_canContinueToUse".} =
  false

proc tick(self: VexRandomMoveGoal) {.impl: "vexrandommovegoal_tick".} =
  let mob = self.mob
  var origin = mob.getBoundOrigin()
  if not mob.hasBoundOrigin():
    origin = initBlockPos(mob.getPos())
  var target = BlockPos()
  var attempt = 0
  while true:
    let ux = mob.random.genrand_int32()
    let uy = mob.random.genrand_int32()
    let uz = mob.random.genrand_int32()
    target.x = int32(ux mod 15'u32) - 7 + origin.x
    target.y = int32(uy mod 11'u32) - 5 + origin.y
    target.z = int32(uz mod 15'u32) - 7 + origin.z
    if mob.getRegion().isEmptyBlock(target):
      break
    inc attempt
    if attempt == 3:
      return

  let at = initVec3(target)
  mob.getMoveControl().setWantedPosition(at, 0.25'f32)
  if mob.getTarget().isNil:
    mob.getLookControl().setLookAt(Vec3(x: float32(target.x) + 0.5'f32, y: float32(target.y) + 0.5'f32,
      z: float32(target.z) + 0.5'f32), 180.0'f32, 20.0'f32)

proc destruct(self: VexRandomMoveGoal) {.impl: "vexrandommovegoal_destruct".} =
  Goal_destruct(self)

proc appendDebugInfo(self: VexRandomMoveGoal, info: var string) {.impl: "vexrandommovegoal_appendDebugInfo".} =
  info.add "VexRandomMoveGoal"
