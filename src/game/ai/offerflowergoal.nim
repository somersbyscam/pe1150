import api
import game/entity/entitytypes
import aitypes

proc construct(self: OfferFlowerGoal, golem: IronGolem) {.impl: "offerflowergoal_construct".} =
  construct(Goal(self))
  self.villager = initTempEPtr[Entity]()
  self.tickCount = 0
  self.golem = golem
  self.setRequiredControlFlags(3)

proc canUse(self: OfferFlowerGoal): bool {.impl: "offerflowergoal_canUse".} =
  let region = self.golem.getRegion()
  if not region.getDimension2().isDay():
    return false
  if nextIntBound(self.golem.random, 8000) != 0:
    return false
  let box = self.golem.aabb.grow(Vec3(x: 6.0'f32, y: 2.0'f32, z: 6.0'f32))
  let e = region.getNearestEntityOfType(self.golem, box, EntityType(0x100))
  if e.isNil:
    return false
  if not e.hasComponent("minecraft:behavior.take_flower"):
    return false
  self.villager.set(e)
  true

proc canContinueToUse(self: OfferFlowerGoal): bool {.impl: "offerflowergoal_canContinueToUse".} =
  if self.villager.lock().isNil:
    return false
  0 < self.tickCount

proc start(self: OfferFlowerGoal) {.impl: "offerflowergoal_start".} =
  self.tickCount = 400
  self.golem.offerFlower(true)

proc stop(self: OfferFlowerGoal) {.impl: "offerflowergoal_stop".} =
  self.golem.offerFlower(false)
  self.villager.unset()

proc tick(self: OfferFlowerGoal) {.impl: "offerflowergoal_tick".} =
  let v = self.villager.lock()
  if not v.isNil:
    self.golem.getLookControl().setLookAt(v, 30.0'f32, 30.0'f32)
  dec self.tickCount

proc appendDebugInfo(self: OfferFlowerGoal, info: var string) {.impl: "offerflowergoal_appendDebugInfo".} =
  info.add "OfferFlower"

proc destruct(self: OfferFlowerGoal) {.impl: "offerflowergoal_destruct".} =
  self.villager.unset()
  Goal_destruct(self)
