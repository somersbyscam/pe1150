import api
import aitypes

proc construct(self: RestrictOpenDoorGoal, mob: Mob) {.impl: "restrictopendoorgoal_construct".} =
  construct(Goal(self))
  self.mob = mob

proc getDoorInfo(self: RestrictOpenDoorGoal): DoorInfo {.impl: "restrictopendoorgoal_getDoorInfo".} =
  if self.mob.village.expired:
    return nil
  self.mob.village.lock().getClosestDoorInfo(self.mob.pos)

proc canUse(self: RestrictOpenDoorGoal): bool {.impl: "restrictopendoorgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.mob.getRegion().getDimension2().isDay():
    return false
  let door = self.getDoorInfo()
  if door.isNil:
    return false
  door.distanceToInsideSqr(self.mob.pos) < 3

proc canContinueToUse(self: RestrictOpenDoorGoal): bool {.impl: "restrictopendoorgoal_canContinueToUse".} =
  if self.mob.getRegion().getDimension2().isDay():
    return false
  let door = self.getDoorInfo()
  if door.isNil:
    return false
  door.isInsideSide(ifloor(self.mob.pos.x), ifloor(self.mob.pos.z))

proc start(self: RestrictOpenDoorGoal) {.impl: "restrictopendoorgoal_start".} =
  self.mob.getNavigation().setCanOpenDoors(false)
  self.mob.getNavigation().setCanPassDoors(false)

proc stop(self: RestrictOpenDoorGoal) {.impl: "restrictopendoorgoal_stop".} =
  self.mob.getNavigation().setCanOpenDoors(true)
  self.mob.getNavigation().setCanPassDoors(true)

proc tick(self: RestrictOpenDoorGoal) {.impl: "restrictopendoorgoal_tick".} =
  let door = self.getDoorInfo()
  if door != nil:
    door.incBookingCount()

proc appendDebugInfo(self: RestrictOpenDoorGoal, info: var string) {.impl: "restrictopendoorgoal_appendDebugInfo".} =
  info.add "RestrictOpenDoor"

proc destruct(self: RestrictOpenDoorGoal) {.impl: "restrictopendoorgoal_destruct".} =
  Goal_destruct(self)
