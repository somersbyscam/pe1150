import api
import game/entity/entitytypes

proc construct(self: TakeFlowerGoal, mob: Mob) {.impl: "takeflowergoal_construct".} =
  construct(Goal(self))
  self.golem = initTempEPtr[Entity]()
  self.pickupTick = 0
  self.takeFlower = false
  self.mob = mob
  self.setRequiredControlFlags(3)

proc canUse(self: TakeFlowerGoal): bool {.impl: "takeflowergoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let region = self.mob.getRegion()
  if not region.getDimension2().isDay():
    return false
  let list = region.getEntities(EntityType(0x314), self.mob.aabb.grow(Vec3(x: 6.0'f32, y: 2.0'f32, z: 6.0'f32)), self.mob)
  var found: IronGolem = nil
  var i = 0
  while i < list[].len:
    let g = IronGolem(list[][i].get)
    inc i
    if 0 < g.getOfferFlowerTick():
      found = g
      break
  if found.isNil:
    return false
  self.golem.set(found)
  true

proc canContinueToUse(self: TakeFlowerGoal): bool {.impl: "takeflowergoal_canContinueToUse".} =
  let g = IronGolem(self.golem.lock())
  if g.isNil:
    return false
  0 < g.getOfferFlowerTick()

proc start(self: TakeFlowerGoal) {.impl: "takeflowergoal_start".} =
  self.pickupTick = int32(self.mob.random.genrand_int32() mod 320'u32)
  self.takeFlower = false
  let g = Mob(self.golem.lock())
  if not g.isNil:
    g.getNavigation().stop()

proc stop(self: TakeFlowerGoal) {.impl: "takeflowergoal_stop".} =
  self.mob.getNavigation().stop()
  self.golem.unset()

proc tick(self: TakeFlowerGoal) {.impl: "takeflowergoal_tick".} =
  let g = self.golem.lock()
  if g.isNil:
    return
  self.mob.getLookControl().setLookAt(g, 30.0'f32, 30.0'f32)
  if IronGolem(g).getOfferFlowerTick() == self.pickupTick:
    discard self.mob.getNavigation().moveTo(g, 0.5'f32)
    self.takeFlower = true
  elif not self.takeFlower:
    return
  if not (self.mob.distanceToSqr(g) >= 4.0'f32):
    IronGolem(g).offerFlower(false)
    self.mob.getNavigation().stop()

proc appendDebugInfo(self: TakeFlowerGoal, info: var string) {.impl: "takeflowergoal_appendDebugInfo".} =
  info.add "TakeFlower"

proc destruct(self: TakeFlowerGoal) {.impl: "takeflowergoal_destruct".} =
  self.golem.unset()
  Goal_destruct(self)
