import api
import gameaiitems
import aitypes

proc construct(self: RestrictSunGoal, mob: Mob) {.impl: "restrictsungoal_construct".} =
  construct(Goal(self))
  self.mob = mob

proc canUse(self: RestrictSunGoal): bool {.impl: "restrictsungoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let dim = self.mob.getRegion().getDimension2()
  if not dim.isDay():
    return false
  if dim.getWeather().isRaining():
    return false
  not itemUsable(self.mob.getArmor(ArmorSlot(0)))

proc start(self: RestrictSunGoal) {.impl: "restrictsungoal_start".} =
  self.mob.getNavigation().setAvoidSun(true)

proc stop(self: RestrictSunGoal) {.impl: "restrictsungoal_stop".} =
  self.mob.getNavigation().setAvoidSun(false)

proc appendDebugInfo(self: RestrictSunGoal, info: var string) {.impl: "restrictsungoal_appendDebugInfo".} =
  info.add "ArrowAttack"

proc destruct(self: RestrictSunGoal) {.impl: "restrictsungoal_destruct".} =
  Goal_destruct(self)
