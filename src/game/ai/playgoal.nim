import api
import game/entity/entitytypes
import aitypes

proc construct(self: PlayGoal, villager: Villager, speed: float32) {.impl: "playgoal_construct".} =
  construct(Goal(self))
  self.villager = villager
  self.friend = initTempEPtr[Entity]()
  self.speed = speed
  self.playTime = 0
  self.setRequiredControlFlags(1)

proc canUse(self: PlayGoal): bool {.impl: "playgoal_canUse".} =
  let mob = self.villager
  if mob.getNavigation().isNil:
    return false
  if not mob.isBaby():
    return false
  if nextIntBound(mob.random, 400) != 0:
    return false
  var friend: Entity = nil
  let list = mob.getRegion().getEntities(EntityType(mob.getEntityTypeId()),
    mob.aabb.grow(Vec3(x: 6.0'f32, y: 3.0'f32, z: 6.0'f32)), mob)
  var minDist = 3.4028235e38'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    inc i
    if e != Entity(mob) and not Villager(e.get).isChasing() and e.isBaby():
      let d = e.distanceToSqr(mob)
      if not (d > minDist):
        friend = e
        minDist = d
  if friend.isNil:
    var pos = Vec3(x: 0, y: 0, z: 0)
    if not RandomPos.getPos(pos, mob, 16, 3):
      return false
  self.friend.set(friend)
  true

proc canContinueToUse(self: PlayGoal): bool {.impl: "playgoal_canContinueToUse".} =
  self.playTime > 0

proc start(self: PlayGoal) {.impl: "playgoal_start".} =
  if not self.friend.lock().isNil:
    self.villager.setChasing(true)
  self.playTime = 1000

proc stop(self: PlayGoal) {.impl: "playgoal_stop".} =
  self.villager.setChasing(false)
  self.friend.unset()

proc tick(self: PlayGoal) {.impl: "playgoal_tick".} =
  dec self.playTime
  let f = self.friend.lock()
  if f.isNil:
    if self.villager.getNavigation().isDone():
      var pos = Vec3(x: 0, y: 0, z: 0)
      if RandomPos.getPos(pos, self.villager, 16, 3):
        discard self.villager.getNavigation().moveTo(pos, self.speed)
  else:
    if 4.0'f32 < self.villager.distanceToSqr(f):
      discard self.villager.getNavigation().moveTo(f, self.speed)

proc appendDebugInfo(self: PlayGoal, info: var string) {.impl: "playgoal_appendDebugInfo".} =
  info.add "Play"

proc destruct(self: PlayGoal) {.impl: "playgoal_destruct".} =
  self.friend.unset()
  Goal_destruct(self)
