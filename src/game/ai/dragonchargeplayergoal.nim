import api
import aitypes

proc construct(self: DragonChargePlayerGoal, dragon: EnderDragon) {.impl: "dragonchargeplayergoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon
  self.setRequiredControlFlags(1)

proc canUse(self: DragonChargePlayerGoal): bool {.impl: "dragonchargeplayergoal_canUse".} =
  if not self.dragon.isSitting():
    return false
  not self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonChargePlayerGoal): bool {.impl: "dragonchargeplayergoal_canContinueToUse".} =
  let p = self.dragon.getTargetPos()
  if zfEq(p.x, 0.0'f32) and zfEq(p.y, 0.0'f32) and zfEq(p.z, 0.0'f32):
    return false
  let t = self.unkc
  if t < 1:
    return true
  self.unkc = t + 1
  t < DragonChargePlayerGoal.CHARGE_RECOVERY_TIME

proc start(self: DragonChargePlayerGoal) {.impl: "dragonchargeplayergoal_start".} =
  self.dragon.setSitting(false)
  self.unkc = 0
  self.dragon.setFlightSpeed(3.0'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  let p = self.dragon.getDimension().getNearestAttackablePlayer(self.dragon, DragonChargePlayerGoal.SITTING_CHARGE_VIEW_RANGE)
  var pos = Vec3(x: 0, y: 0, z: 0)
  if not p.isNil:
    pos = p.pos
  self.dragon.setTargetPos(pos)

proc stop(self: DragonChargePlayerGoal) {.impl: "dragonchargeplayergoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.unkc = 0
  self.dragon.setFlightSpeed(0.6'f32)
  self.dragon.setTarget(nil)

proc tick(self: DragonChargePlayerGoal) {.impl: "dragonchargeplayergoal_tick".} =
  let q = self.dragon.getTargetPos()
  let dx = self.dragon.pos.x - q.x
  let dy = self.dragon.pos.y - q.y
  let dz = self.dragon.pos.z - q.z
  let d = dz * dz + dx * dx + dy * dy
  if not (d >= 100.0'f32) or 22500.0'f32 < d or self.dragon.unkd8 or self.dragon.unkd9:
    inc self.unkc

proc appendDebugInfo(self: DragonChargePlayerGoal, info: var string) {.impl: "dragonchargeplayergoal_appendDebugInfo".} =
  info.add "DragonChargePlayer"

proc destruct(self: DragonChargePlayerGoal) {.impl: "dragonchargeplayergoal_destruct".} =
  Goal_destruct(self)
