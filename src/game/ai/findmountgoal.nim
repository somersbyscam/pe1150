import api
import game/entity/entitytypes

proc construct(self: FindMountGoal, mob: Mob, a1: float32) {.impl: "findmountgoal_construct".} =
  construct(Goal(self))
  self.target = initTempEPtr[Entity]()
  self.unk20 = a1
  self.mob = mob
  self.setRequiredControlFlags(3)

proc destruct(self: FindMountGoal) {.impl: "findmountgoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)

proc canUse(self: FindMountGoal): bool {.impl: "findmountgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.mob.getTarget().isNil:
    return false
  if self.mob.isRiding():
    return false
  let r = self.unk20
  let list = self.mob.getRegion().getEntities2(EntityType(0x100), self.mob.aabb.grow(Vec3(x: r, y: r, z: r)), false)
  var best = -1.0'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    inc i
    if not e.hasCategory(EntityCategory(2)):
      continue
    if e.getUniqueID().id == self.mob.getUniqueID().id:
      continue
    if not e.isAlive():
      continue
    if not e.canAddRider(self.mob):
      continue
    let d = e.distanceToSqr(Entity(self.mob))
    if not (best >= 0.0'f32) or not (d >= best):
      best = d
      self.target.set(e)
  if self.target.lock().isNil:
    return false
  let n = self.mob.getLevel().getRandom().genrand_int32()
  self.unk24 = int32(n mod 7'u32) + 4
  let nav = self.mob.getNavigation()
  nav.moveTo(self.target.lock(), 1.0'f32)

proc canContinueToUse(self: FindMountGoal): bool {.impl: "findmountgoal_canContinueToUse".} =
  let target = self.target.lock()
  if target.isNil or not target.isAlive() or self.mob.isRiding() or not target.canAddRider(self.mob):
    self.mob.setTarget(nil)
    return false
  true

proc start(self: FindMountGoal) {.impl: "findmountgoal_start".} =
  discard

proc stop(self: FindMountGoal) {.impl: "findmountgoal_stop".} =
  discard

proc reachDistance(self: FindMountGoal): float32 {.raises: [].} =
  let w = self.mob.width
  w + w + 2.0'f32 + self.target.lock().width

proc tick(self: FindMountGoal) {.impl: "findmountgoal_tick".} =
  let target = self.target.lock()
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  let r = self.reachDistance()
  let pos = target.getPos()
  if Entity(self.mob) != target:
    let v = Vec3(x: pos.x, y: target.aabb.min.y, z: pos.z)
    if not (self.mob.distanceToSqr(v) >= r * r) and target.isAlive():
      discard self.mob.startRiding(target)
      return
  let t = self.unk24
  self.unk24 = t - 1
  if t > 1:
    return
  let n = self.mob.getLevel().getRandom().genrand_int32()
  self.unk24 = int32(n mod 7'u32) + 4
  discard self.mob.getNavigation().moveTo(target, 1.0'f32)

proc getAttackReachSqr(self: FindMountGoal): float32 {.impl: "findmountgoal_getAttackReachSqr".} =
  let r = self.reachDistance()
  r * r

proc appendDebugInfo(self: FindMountGoal, info: var string) {.impl: "findmountgoal_appendDebugInfo".} =
  info.add "FindMount"
