import api
import aitypes

proc construct(self: AvoidMobTypeGoal, mob: Mob, avoidTypes: seq[MobDescriptor], maxDist: float32, a3: float32, a4: float32, a5: float32) {.impl: "avoidmobtypegoal_construct".} =
  construct(AvoidMobGoal(self), mob, maxDist, a3, a4, a5)
  self.avoidTypes = avoidTypes
  self.debugName = ""

proc findNearestEntityToAvoid(self: AvoidMobTypeGoal): Entity {.impl: "avoidmobtypegoal_findNearestEntityToAvoid".} =
  for desc in self.avoidTypes:
    let d = desc.maxDist
    var list = self.mob.getRegion().getEntities(self.mob, self.mob.aabb.grow(Vec3(x: d, y: d, z: d)))[]
    if list.len == 0:
      continue
    sortByDistance(list, self.mob)
    for e in list:
      if e.description.typeFamily.isNil:
        continue
      if not e.hasCategory(EntityCategory(2)):
        continue
      var params: VariantParameterList
      params.setMobParameter("self", self.mob)
      params.setParameter("other", e)
      if self.mob.getTarget() != nil:
        params.setParameter("target", self.mob.getTarget())
      if desc.filter.evaluate(self.mob, params):
        if not e.hasCategory(EntityCategory(1)) or not e.isCreative():
          self.unk10 = desc.unk6c
          self.unk14 = desc.unk70
          self.debugName = e.description.identifier.id
          return e
  nil

proc appendDebugInfo(self: AvoidMobTypeGoal, info: var string) {.impl: "avoidmobtypegoal_appendDebugInfo".} =
  info.add "AvoidMobType["
  info.add self.debugName
  info.add "]"

proc destruct(self: AvoidMobTypeGoal) {.impl: "avoidmobtypegoal_destruct".} =
  self.debugName = ""
  self.avoidTypes = @[]
  AvoidMobGoal_destruct(self)
