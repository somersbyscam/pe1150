import api
import game/entity/entitytypes
import aitypes

proc construct(self: AvoidMobGoal, mob: Mob, maxDist: float32, a2: float32, a3: float32, a4: float32) {.impl: "avoidmobgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.maxDist = maxDist
  self.unk10 = a2
  self.unk14 = a3
  self.unk18 = a4
  self.toAvoid = initTempEPtr[Entity]()
  self.path = nil
  self.setRequiredControlFlags(1)

proc findNearestEntityToAvoid(self: AvoidMobGoal): Entity {.impl: "avoidmobgoal_findNearestEntityToAvoid".} =
  let mob = self.mob
  let region = mob.getRegion()
  let e = region.getNearestEntityNotOfType(mob, mob.getPos(), self.maxDist, EntityType(mob.getEntityTypeId()))
  let pl = region.getDimension2().getNearestPlayer(mob, self.maxDist)
  if pl.isNil:
    return e
  var r = Entity(pl)
  if not e.isNil:
    if mob.distanceToSqr(e) <= mob.distanceToSqr(r):
      r = e
  r

proc canUse(self: AvoidMobGoal): bool {.impl: "avoidmobgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  self.toAvoid.set(self.findNearestEntityToAvoid())
  let e = self.toAvoid.lock()
  if e.isNil:
    return false
  var dest = Vec3(x: 0, y: 0, z: 0)
  if not RandomPos.getPosAvoid(dest, self.mob, 16, 7, e.getPos()):
    return false
  let toDest = e.distanceToSqr(dest)
  let toMob = e.distanceToSqr(self.mob)
  if not (toMob <= toDest):
    return false
  let strength = e.getStrength()
  if strength > 0 and 1.0'f32 > self.unk18:
    let n = ftrunc(1.0'f32 / self.unk18)
    var r = 0'u32
    if n != 0:
      r = e.getLevel().getRandom().genrand_int32() mod uint32(n)
    if strength < int32(r):
      return false
  self.path = self.mob.getNavigation().createPath(dest)
  not self.path.isNil

proc canContinueToUse(self: AvoidMobGoal): bool {.impl: "avoidmobgoal_canContinueToUse".} =
  if self.mob.getNavigation().isNil:
    return false
  not self.mob.getNavigation().isDone()

proc start(self: AvoidMobGoal) {.impl: "avoidmobgoal_start".} =
  let p = self.path
  self.path = nil
  discard self.mob.getNavigation().moveTo(p, self.unk10)

proc stop(self: AvoidMobGoal) {.impl: "avoidmobgoal_stop".} =
  self.toAvoid.unset()

proc tick(self: AvoidMobGoal) {.impl: "avoidmobgoal_tick".} =
  let e = self.toAvoid.lock()
  if not e.isNil:
    let d = self.mob.distanceToSqr(self.toAvoid.lock())
    let nav = self.mob.getNavigation()
    nav.setSpeed(if 49.0'f32 <= d: self.unk10 else: self.unk14)

proc appendDebugInfo(self: AvoidMobGoal, info: var string) {.impl: "avoidmobgoal_appendDebugInfo".} =
  info.add "AvoidMob"

proc destruct(self: AvoidMobGoal) {.impl: "avoidmobgoal_destruct".} =
  self.path = nil
  self.toAvoid.unset()
  Goal_destruct(self)
