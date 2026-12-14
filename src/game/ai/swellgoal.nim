import api
import game/entity/entitytypes
import aitypes

proc construct(self: SwellGoal, creeper: Creeper, startDist: float32, stopDist: float32) {.impl: "swellgoal_construct".} =
  construct(Goal(self))
  self.creeper = creeper
  self.startDist = startDist
  self.stopDist = stopDist
  self.target = initTempEPtr[Entity]()
  self.setRequiredControlFlags(1)

proc canUse(self: SwellGoal): bool {.impl: "swellgoal_canUse".} =
  if self.creeper.getNavigation().isNil:
    return false
  if self.creeper.getSwellDir() > 0:
    return true
  let target = self.creeper.getTarget()
  if target.isNil:
    return false
  not (self.creeper.aabb.distanceTo(target.aabb) >= self.startDist)

proc start(self: SwellGoal) {.impl: "swellgoal_start".} =
  self.creeper.getNavigation().stop()
  self.target.set(self.creeper.getTarget())

proc stop(self: SwellGoal) {.impl: "swellgoal_stop".} =
  self.target.unset()

proc tick(self: SwellGoal) {.impl: "swellgoal_tick".} =
  let target = self.target.lock()
  if target.isNil:
    if self.creeper.isIgnited():
      return
    self.creeper.setSwellDir(-1)
  elif self.creeper.aabb.distanceTo(target.aabb) > self.stopDist:
    self.creeper.setSwellDir(-1)
  elif not self.creeper.getSensing()[].canSee(target):
    self.creeper.setSwellDir(-1)
  else:
    self.creeper.setSwellDir(1)

proc appendDebugInfo(self: SwellGoal, info: var string) {.impl: "swellgoal_appendDebugInfo".} =
  info.add "Swell"

proc destruct(self: SwellGoal) {.impl: "swellgoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)
