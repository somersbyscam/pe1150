import gamemath
import api
import game/entity/entitytypes
import aitypes

proc construct(self: FollowCaravanGoal, mob: Mob, speed: float32, maxCaravanSize: int32, types: seq[MobDescriptor]) {.impl: "followcaravangoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.parent = initTempEPtr[Entity]()
  self.speed = speed
  self.baseSpeed = speed
  self.unk2c = 0
  self.maxCaravanSize = maxCaravanSize
  self.types = types
  self.setRequiredControlFlags(1)

proc canUse(self: FollowCaravanGoal): bool {.impl: "followcaravangoal_canUse".} =
  if self.mob.isLeashed():
    return false
  if self.mob.inCaravan():
    return false
  if self.mob.getNavigation().isNil:
    return false
  var best: Entity = nil
  var bestDist = cast[float32](0x7f7fffff'u32)
  let region = self.mob.getRegion()
  let list = region.getEntities(self.mob, self.mob.aabb.grow(Vec3(x: 9.0'f32, y: 4.0'f32, z: 9.0'f32)))
  for e in list[]:
    if e.hasCategory(EntityCategory(2)) and not e.isRemoved() and Mob(e.get).inCaravan() and
        not Mob(e.get).hasCaravanTail():
      let d = self.mob.distanceToSqr(e)
      if not (d > bestDist):
        best = e
        bestDist = d
  if best.isNil:
    if list[].len == 0:
      return false
    for e in list[]:
      if e.hasCategory(EntityCategory(2)) and not e.isRemoved() and e.isLeashed() and
          not Mob(e.get).hasCaravanTail():
        let d = self.mob.distanceToSqr(e)
        if not (d > bestDist):
          best = e
          bestDist = d
  if not (4.0'f32 <= bestDist) or best.isNil:
    return false
  if not best.isLeashed() and not self.firstIsLeashed(Mob(best), 1):
    return false
  if self.types.len != 0 and not self.checkCaravanType(Mob(best)):
    return false
  self.mob.joinCaravan(Mob(best))
  true

proc firstIsLeashed(self: FollowCaravanGoal, mob: Mob, depth: int32): bool {.impl: "followcaravangoal_firstIsLeashed".} =
  if depth >= self.maxCaravanSize -% 1:
    return false
  if not mob.inCaravan():
    return false
  let head = mob.getLevel().fetchEntity(mob.getCaravanHead(), false)
  if head.isNil or head.isRemoved() or not head.hasCategory(EntityCategory(2)):
    return false
  if head.isLeashed():
    return true
  self.firstIsLeashed(Mob(head), depth + 1)

proc checkCaravanType(self: FollowCaravanGoal, mob: Mob): bool {.impl: "followcaravangoal_checkCaravanType".} =
  if not mob.inCaravan() and not mob.isLeashed():
    return false
  for desc in self.types:
    var params: VariantParameterList
    self.mob.initParams(params)
    params.setMobParameter("other", mob)
    if desc.filter.evaluate(self.mob, params):
      let head = mob.getLevel().fetchEntity(mob.getCaravanHead(), false)
      if head.isNil:
        return true
      if head.isRemoved() or not head.hasCategory(EntityCategory(2)):
        return false
      return self.checkCaravanType(Mob(head))
  false

proc canContinueToUse(self: FollowCaravanGoal): bool {.impl: "followcaravangoal_canContinueToUse".} =
  if not self.mob.inCaravan():
    return false
  if not self.firstIsLeashed(self.mob, 0):
    return false
  let head = self.mob.getLevel().fetchEntity(self.mob.getCaravanHead(), false)
  if head.isNil or head.isRemoved() or not head.hasCategory(EntityCategory(2)):
    return false
  let d = self.mob.distanceToSqr(head)
  if d > 676.0'f32:
    if not (float64(self.speed) > float64(self.baseSpeed) * 1.5'f64):
      self.speed = float32(float64(self.speed) * 1.2'f64)
      self.unk2c = 40
      return true
    if self.unk2c == 0:
      return false
  if self.unk2c > 0:
    dec self.unk2c
  true

proc start(self: FollowCaravanGoal) {.impl: "followcaravangoal_start".} =
  self.unk2c = 0
  self.speed = self.baseSpeed

proc stop(self: FollowCaravanGoal) {.impl: "followcaravangoal_stop".} =
  self.mob.leaveCaravan()
  self.speed = self.baseSpeed

proc tick(self: FollowCaravanGoal) {.impl: "followcaravangoal_tick".} =
  if not self.mob.inCaravan():
    return
  let head = self.mob.getLevel().fetchEntity(self.mob.getCaravanHead(), false)
  if head.isNil or head.isRemoved() or not head.hasCategory(EntityCategory(2)):
    return
  let dist = self.mob.distanceTo(head)
  let mob = self.mob
  var dx = head.pos.x - mob.pos.x
  var dy = head.pos.y - mob.pos.y
  var dz = head.pos.z - mob.pos.z
  let len = sqrt(dz * dz + dx * dx + dy * dy)
  if len >= cast[float32](0x38d1b717'u32):
    let inv = 1.0'f32 / len
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  var m = dist + -2.0'f32
  m = maxss(0.0'f32, m)
  let nav = mob.getNavigation()
  let at = Vec3(x: dx * m + self.mob.pos.x, y: dy * m + self.mob.pos.y, z: dz * m + self.mob.pos.z)
  discard nav.moveTo(at, self.speed)

proc appendDebugInfo(self: FollowCaravanGoal, info: var string) {.impl: "followcaravangoal_appendDebugInfo".} =
  info.add "FollowCaravan"

proc destruct(self: FollowCaravanGoal) {.impl: "followcaravangoal_destruct".} =
  self.types = @[]
  self.parent.unset()
  Goal_destruct(self)
