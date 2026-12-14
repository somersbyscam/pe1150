import api
import aitypes

proc construct(self: MoveThroughVillageGoal, mob: Mob, speed: float32, onlyAtNight: bool) {.impl: "movethroughvillagegoal_construct".} =
  construct(Goal(self))
  self.speed = speed
  self.path = nil
  self.doorInfo = nil
  self.onlyAtNight = onlyAtNight
  self.visited = @[]
  self.mob = mob
  self.setRequiredControlFlags(1)

proc pickDoor(self: MoveThroughVillageGoal, village: Village): DoorInfo {.raises: [].} =
  var best: DoorInfo = nil
  var bestDist = 0x7fffffff'i32
  let pos = BlockPos(x: ifloor(self.mob.pos.x), y: ifloor(self.mob.pos.y), z: ifloor(self.mob.pos.z))
  for door in village.getDoorInfos():
    let d = door.distanceToSqr(pos)
    if d < bestDist:
      if not self.hasVisited(door):
        bestDist = d
        best = door
  best

proc canUse(self: MoveThroughVillageGoal): bool {.impl: "movethroughvillagegoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.visited.len > 15:
    self.visited.setLen(self.visited.len - 1)
  let region = self.mob.getRegion()
  if self.onlyAtNight:
    if region.getDimension2().isDay():
      return false
  let village = self.mob.getLevel().getVillages().fetchClosestVillage(initBlockPos(self.mob.pos), 0)
  if village.isNil:
    return false
  self.doorInfo = self.pickDoor(village)
  if self.doorInfo.isNil:
    return false
  let nav = self.mob.getNavigation()
  let canOpen = nav.canOpenDoors()
  nav.setCanOpenDoors(false)
  self.path = nav.createPath(self.doorInfo.getPositionConst())
  nav.setCanOpenDoors(canOpen)
  if not self.path.isNil:
    return true
  var found = Vec3()
  if not RandomPos.getPosTowards(found, self.mob, 10, 7, self.doorInfo.getPositionConst()):
    return false
  nav.setCanOpenDoors(false)
  self.path = nav.createPath(found)
  nav.setCanOpenDoors(canOpen)
  not self.path.isNil

proc updateVisited(self: MoveThroughVillageGoal) {.impl: "movethroughvillagegoal_updateVisited".} =
  if self.visited.len > 15:
    self.visited.setLen(self.visited.len - 1)

proc getNextDoorInfo(self: MoveThroughVillageGoal, village: Village): DoorInfo {.impl: "movethroughvillagegoal_getNextDoorInfo".} =
  self.pickDoor(village)

proc canContinueToUse(self: MoveThroughVillageGoal): bool {.impl: "movethroughvillagegoal_canContinueToUse".} =
  if self.mob.getNavigation().isDone():
    return false
  let w = self.mob.width + 4.0'f32
  w * w < self.mob.distanceToSqr(self.doorInfo.getPositionConst())

proc start(self: MoveThroughVillageGoal) {.impl: "movethroughvillagegoal_start".} =
  let p = self.path
  self.path = nil
  discard self.mob.getNavigation().moveTo(p, self.speed)

proc stop(self: MoveThroughVillageGoal) {.impl: "movethroughvillagegoal_stop".} =
  let nav = self.mob.getNavigation()
  if not nav.isDone():
    let indoor = Vec3(x: float32(self.doorInfo.getIndoorX()), y: float32(self.doorInfo.getIndoorY()),
      z: float32(self.doorInfo.getIndoorZ()))
    if 16.0'f32 <= self.mob.distanceToSqr(indoor):
      return
  if not nav.isDone():
    if 16.0'f32 <= self.mob.distanceToSqr(self.doorInfo.getPositionConst()):
      return
  self.visited.add unowned(self.doorInfo)

proc hasVisited(self: MoveThroughVillageGoal, door: DoorInfo): bool {.impl: "movethroughvillagegoal_hasVisited".} =
  for v in self.visited:
    let a = v.getPositionConst()
    let b = door.getPositionConst()
    if zfEq(a.x, b.x) and zfEq(a.y, b.y) and zfEq(a.z, b.z):
      return true
  false

proc appendDebugInfo(self: MoveThroughVillageGoal, info: var string) {.impl: "movethroughvillagegoal_appendDebugInfo".} =
  info.add "MoveThroughVillage"

proc destruct(self: MoveThroughVillageGoal) {.impl: "movethroughvillagegoal_destruct".} =
  self.visited = @[]
  self.path = nil
  Goal_destruct(self)
