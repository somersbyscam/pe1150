import api
import game/entity/entitytypes
import aitypes
import gamemath

proc construct(self: LookAtEntityGoal, mob: Mob, filter: DefinitionFilter, lookDistance: float32, probability: float32, minLookTime: int32, maxLookTime: int32, angleOfViewX: int32, angleOfViewY: int32) {.impl: "lookatentitygoal_construct".} =
  construct(Goal(self))
  self.lookAt = initTempEPtr[Entity]()
  self.lookDistance = lookDistance
  self.angleOfViewX = angleOfViewX div 2
  self.angleOfViewY = angleOfViewY div 2
  self.lookTime = 0
  self.minLookTime = minLookTime
  self.maxLookTime = maxLookTime
  self.probability = probability
  self.filter = filter
  self.mob = mob
  self.setRequiredControlFlags(2)

proc destruct(self: LookAtEntityGoal) {.impl: "lookatentitygoal_destruct".} =
  self.lookAt.unset()
  Goal_destruct(self)

proc canUse(self: LookAtEntityGoal): bool {.impl: "lookatentitygoal_canUse".} =
  if self.probability <= nextFloat01(self.mob.getLevel().getRandom()):
    return false
  let d = self.lookDistance
  var list = self.mob.getRegion().getEntities(self.mob, self.mob.aabb.grow(Vec3(x: d, y: d, z: d)))[]
  if list.len != 0:
    sortByDistance(list, self.mob)
    for e in list:
      var params: VariantParameterList
      params.setMobParameter("self", self.mob)
      params.setParameter("other", e)
      if self.mob.getTarget() != nil:
        params.setParameter("target", self.mob.getTarget())
      if self.filter.evaluate(self.mob, params) and self.withinFieldOfView(e):
        self.lookAt.set(e)
        break
  not self.lookAt.lock().isNil

proc withinFieldOfView(self: LookAtEntityGoal, entity: Entity): bool {.impl: "lookatentitygoal_withinFieldOfView".} =
  if self.angleOfViewX != 0x168 or self.angleOfViewY != 0x168:
    let a = entity.getAttachPos(EntityLocation(3))
    let b = self.mob.getAttachPos(EntityLocation(3))
    let dx = a.x - b.x
    let dz = a.z - b.z
    var yaw = arctan2(float64(dz), float64(dx))
    yaw = yaw * float64(aiRadDeg) + -90.0
    let head = self.mob.getYHeadRot()
    let pitchRad = arctan2(float64(a.y - b.y), float64(sqrt(dz * dz + dx * dx)))
    let pitch = -float32(float64(aiRadDeg) * pitchRad)
    let yawDiff = float32(yaw - float64(head))
    if not (abs(wrapDegrees(pitch)) > float32(self.angleOfViewX)):
      return not (abs(wrapDegrees(yawDiff)) > float32(self.angleOfViewY))
    return false
  true

proc canContinueToUse(self: LookAtEntityGoal): bool {.impl: "lookatentitygoal_canContinueToUse".} =
  let target = self.lookAt.lock()
  if target.isNil:
    return false
  if not target.isAlive():
    return false
  if self.mob.distanceToSqr(self.lookAt.lock()) > self.lookDistance * self.lookDistance:
    return false
  if not self.withinFieldOfView(self.lookAt.lock()):
    return false
  self.lookTime > 0

proc start(self: LookAtEntityGoal) {.impl: "lookatentitygoal_start".} =
  let span = uint32(self.maxLookTime - self.minLookTime)
  var r = 0'u32
  if span != 0:
    r = self.mob.getLevel().getRandom().genrand_int32() mod span
  self.lookTime = int32(r) + self.minLookTime

proc stop(self: LookAtEntityGoal) {.impl: "lookatentitygoal_stop".} =
  self.lookAt.unset()

proc tick(self: LookAtEntityGoal) {.impl: "lookatentitygoal_tick".} =
  let look = self.mob.getLookControl()
  let t = self.lookAt.lock()
  let x = t.pos.x
  let y = t.pos.y
  let hh = t.getHeadHeight()
  let z = self.lookAt.lock().pos.z
  look.setLookAt(Vec3(x: x, y: y + hh, z: z), 10.0'f32, self.mob.getMaxHeadXRot())
  dec self.lookTime

proc appendDebugInfo(self: LookAtEntityGoal, info: var string) {.impl: "lookatentitygoal_appendDebugInfo".} =
  info.add "LookAtEntity"
