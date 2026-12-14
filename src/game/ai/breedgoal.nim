import api
import gamemath
import game/entity/entitytypes

proc construct(self: BreedGoal, mob: Mob, speed: float32) {.impl: "breedgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.partner = initTempEPtr[Entity]()
  self.loveTime = 0
  self.speed = speed
  self.setRequiredControlFlags(3)

proc canUse(self: BreedGoal): bool {.impl: "breedgoal_canUse".} =
  if not self.mob.isInLove():
    return false
  if self.mob.getNavigation().isNil:
    return false
  self.partner.set(self.moveToFreePartner())
  not self.partner.lock().isNil

proc moveToFreePartner(self: BreedGoal): Entity {.impl: "breedgoal_moveToFreePartner".} =
  let mob = self.mob
  let list = mob.getRegion().getEntities(mob, mob.aabb.grow(Vec3(x: 8.0'f32, y: 8.0'f32, z: 8.0'f32)))
  let nav = mob.getNavigation()
  var best: Entity = nil
  var minDist = 3.4028235e38'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    inc i
    if mob.canMate(e):
      let d = e.distanceToSqr(mob)
      if not (d >= minDist) and nav.moveTo(e, self.speed) and not nav.getPath().isNil:
        let endPos = nav.getPath().getEndPos()
        let r1 = mob.getRadius()
        let pos = e.getPos()
        let r2 = e.getRadius()
        let dist = ((-r1) - r2) + sqrt((endPos.z - pos.z) * (endPos.z - pos.z) +
          (endPos.x - pos.x) * (endPos.x - pos.x) + (endPos.y - pos.y) * (endPos.y - pos.y))
        if dist <= 0.6'f32:
          minDist = d
        if not (dist > 0.6'f32):
          best = e
  best

proc canContinueToUse(self: BreedGoal): bool {.impl: "breedgoal_canContinueToUse".} =
  let p = self.partner.lock()
  if p.isNil:
    return false
  if not p.isAlive():
    return false
  if not p.isInLove():
    return false
  if self.loveTime > 0x3b:
    return false
  if not (self.mob.distanceToSqr(p) > 9.0'f32):
    return true
  let nav = self.mob.getNavigation()
  let path = nav.getPath()
  if not path.isNil:
    if path.endsInXZ(p.getPos()):
      return true
  if not nav.moveTo(p, self.speed):
    return false
  let path2 = nav.getPath()
  if path2.isNil:
    return false
  let endPos = path2.getEndPos()
  let r1 = self.mob.getRadius()
  let pos = p.getPos()
  let r2 = p.getRadius()
  not (((-r1) - r2) + sqrt((endPos.z - pos.z) * (endPos.z - pos.z) +
    (endPos.x - pos.x) * (endPos.x - pos.x) + (endPos.y - pos.y) * (endPos.y - pos.y)) > 0.6'f32)

proc isCloseEnoughToBreed(self: BreedGoal, a: Vec3, aSize: float32, b: Vec3, bSize: float32): bool {.impl: "breedgoal_isCloseEnoughToBreed".} =
  not (((-aSize) - bSize) + sqrt((a.z - b.z) * (a.z - b.z) + (a.x - b.x) * (a.x - b.x) +
    (a.y - b.y) * (a.y - b.y)) > 0.6'f32)

proc stop(self: BreedGoal) {.impl: "breedgoal_stop".} =
  self.partner.unset()
  self.loveTime = 0

proc tick(self: BreedGoal) {.impl: "breedgoal_tick".} =
  let look = self.mob.getLookControl()
  look.setLookAt(self.partner.lock(), 10.0'f32, self.mob.getMaxHeadXRot())
  discard self.mob.getNavigation().moveTo(self.partner.lock(), self.speed)
  inc self.loveTime
  if self.loveTime == 0x3c:
    discard self.mob.getRadius()
    discard self.partner.lock().getRadius()
    discard self.mob.distanceTo(self.partner.lock().getPos())
    let mob = self.mob
    let pos = mob.getPos()
    let r1 = mob.getRadius()
    let q = self.partner.lock().getPos()
    let r2 = self.partner.lock().getRadius()
    if not ((sqrt((pos.z - q.z) * (pos.z - q.z) + (pos.x - q.x) * (pos.x - q.x) +
        (pos.y - q.y) * (pos.y - q.y)) - r1) - r2 > 0.6'f32):
      mob.getBreedableComponent().mate(Mob(self.partner.lock()))

proc breed(self: BreedGoal) {.impl: "breedgoal_breed".} =
  self.mob.getBreedableComponent().mate(Mob(self.partner.lock()))

proc appendDebugInfo(self: BreedGoal, info: var string) {.impl: "breedgoal_appendDebugInfo".} =
  info.add "Breed"

proc destruct(self: BreedGoal) {.impl: "breedgoal_destruct".} =
  self.partner.unset()
  Goal_destruct(self)
