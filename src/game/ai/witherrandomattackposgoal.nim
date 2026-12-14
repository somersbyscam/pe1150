import gamemath
import api
import aitypes

proc construct(self: WitherRandomAttackPosGoal, mob: Mob, speed: float32, xzDist: int32, yDist: int32) {.impl: "witherrandomattackposgoal_construct".} =
  construct(RandomStrollGoal(self), mob, speed, xzDist, yDist)
  self.unk24 = false
  self.setRequiredControlFlags(3)

proc canUse(self: WitherRandomAttackPosGoal): bool {.impl: "witherrandomattackposgoal_canUse".} =
  let mob = self.mob
  if mob.getTarget().isNil:
    return false
  let wither = WitherBoss(mob)
  if wither.isPowered():
    return false
  if not wither.wantsToMove():
    return false
  let tp = mob.getTarget().getPos()
  if self.unk24:
    return false
  var dest = Vec3()
  if not RandomPos.getPos(dest, mob, self.xzDist, self.yDist):
    return false
  let mp = mob.getPos()
  dest.x = dest.x - mp.x
  dest.z = dest.z - mp.z
  let len = sqrt(dest.z * dest.z + dest.x * dest.x)
  var dy = 0.0'f32
  if len >= cast[float32](0x38d1b717'u32):
    let inv = 1.0'f32 / len
    dest.x = dest.x * inv
    dest.z = dest.z * inv
  else:
    dest.x = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dest.z = Vec3.ZERO.z
  let d = float32(self.xzDist)
  dest.x = dest.x * d + tp.x
  dest.y = dy * d + tp.y
  dest.z = dest.z * d + tp.z
  self.wantedPos = Vec3(x: dest.x, y: mob.getPos().y, z: dest.z)
  true

proc canContinueToUse(self: WitherRandomAttackPosGoal): bool {.impl: "witherrandomattackposgoal_canContinueToUse".} =
  RandomStrollGoal_canContinueToUse(self)

proc start(self: WitherRandomAttackPosGoal) {.impl: "witherrandomattackposgoal_start".} =
  self.unk24 = true
  let wither = WitherBoss(self.mob)
  wither.setIsPathing(true)
  wither.setFlightSpeed(wither.getFlightSpeed() * 15.0'f32)
  RandomStrollGoal_start(self)

proc stop(self: WitherRandomAttackPosGoal) {.impl: "witherrandomattackposgoal_stop".} =
  self.unk24 = false
  let wither = WitherBoss(self.mob)
  wither.setFlightSpeed(wither.getFlightSpeed() * cast[float32](0x3d888889'u32))
  wither.setWantsToMove(false)
  wither.setIsPathing(false)
  wither.setShotDelay(0x14)
  Goal_stop(self)

proc destruct(self: WitherRandomAttackPosGoal) {.impl: "witherrandomattackposgoal_destruct".} =
  Goal_destruct(self)
