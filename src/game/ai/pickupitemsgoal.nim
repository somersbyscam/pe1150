import api
import game/entity/entitytypes

proc construct(self: PickupItemsGoal, mob: Mob, speed: float32, a2: bool, a3: int32, goalDist: float32) {.impl: "pickupitemsgoal_construct".} =
  construct(Goal(self))
  self.target = initTempEPtr[Entity]()
  self.unk20 = default(Vec3)
  self.mob = mob
  self.unk30 = a3
  self.speed = speed
  self.unk38 = a2
  self.path = nil
  self.goalDistSq = goalDist * goalDist
  self.unk48 = 0
  self.setRequiredControlFlags(3)

proc canUse(self: PickupItemsGoal): bool {.impl: "pickupitemsgoal_canUse".} =
  if self.mob.description.shareables.isNil:
    return false
  if not self.mob.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    return false
  let r = float32(self.unk30)
  let list = self.mob.getRegion().getEntities(EntityType(0x40), self.mob.aabb.grow(Vec3(x: r, y: 0, z: r)), nil)
  var best: Entity = nil
  for e in list[]:
    if e.isRemoved() or not e.hasCategory(EntityCategory(0x400)):
      continue
    if ItemEntity(e.get).unkd14 > 0:
      continue
    if not self.mob.getShareableComponent().isNil:
      if not self.mob.getShareableComponent()[].willPickup(ItemEntity(e.get).item):
        continue

    if not best.isNil and e.distanceToSqr(Entity(self.mob)) >= 0.0'f32:
      continue
    best = e
  if best.isNil:
    return false
  self.target.set(best)
  let nav = self.mob.getNavigation()
  self.path = nav.createPath(self.target.lock())
  not self.path.isNil

proc canContinueToUse(self: PickupItemsGoal): bool {.impl: "pickupitemsgoal_canContinueToUse".} =
  if self.mob.description.shareables.isNil:
    return false
  let t = self.target.lock()
  if t.isNil:
    return false
  if not t.isAlive():
    return false
  self.mob.isWithinRestriction(initBlockPos(t.pos.x, t.pos.y, t.pos.z))

proc start(self: PickupItemsGoal) {.impl: "pickupitemsgoal_start".} =
  let p = self.path
  self.path = nil
  discard self.mob.getNavigation().moveTo(p, self.speed)
  self.unk48 = 10

proc stop(self: PickupItemsGoal) {.impl: "pickupitemsgoal_stop".} =
  self.target.unset()
  self.mob.getNavigation().stop()

proc tick(self: PickupItemsGoal) {.impl: "pickupitemsgoal_tick".} =
  let t = self.target.lock()
  if t.isNil:
    return
  if not t.isAlive():
    return
  self.mob.getLookControl().setLookAt(t, 30.0'f32, 30.0'f32)
  let distSq = self.mob.distanceToSqr(Vec3(x: t.pos.x, y: t.aabb.min.y, z: t.pos.z))
  dec self.unk48
  block repath:
    if not self.unk38:
      if not self.mob.getSensing()[].canSee(t):
        break repath
    if 0 < self.unk48 or not (t.distanceToSqr(self.unk20) >= self.goalDistSq):
      break repath
    self.unk20 = t.getPos()
    let r = self.mob.getLevel().getRandom().genrand_int32()
    var wait = int32(r mod 7'u32) + 4
    if not (distSq > 1024.0'f32):
      if 256.0'f32 < distSq:
        wait = int32(r mod 7'u32) + 9
    else:
      wait = int32(r mod 7'u32) + 14
    self.unk48 = wait
    if not self.mob.getNavigation().moveTo(t, self.speed):
      self.unk48 = self.unk48 + 0xf
  if not (distSq > self.goalDistSq):
    self.mob.pickUpItem(ItemEntity(t))
    self.target.unset()

proc appendDebugInfo(self: PickupItemsGoal, info: var string) {.impl: "pickupitemsgoal_appendDebugInfo".} =
  info.add "PickupItems"

proc destruct(self: PickupItemsGoal) {.impl: "pickupitemsgoal_destruct".} =
  self.path = nil
  self.target.unset()
  Goal_destruct(self)
