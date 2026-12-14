import api
import game/components/componentstypes

proc construct(self: var TargetNearbyComponent, entity: Entity) {.impl: "targetnearbycomponent_construct".} =
  self.entity = entity
  self.unk4 = -1.0

proc initFromDefinition(self: var TargetNearbyComponent) {.impl: "targetnearbycomponent_initFromDefinition".} = self.unk4 = -1.0

proc tick(self: var TargetNearbyComponent) {.impl: "targetnearbycomponent_tick".} =
  let descriptor = self.entity.description
  if self.entity.getTarget() == nil:
    self.unk4 = -1.0
    self.inside = false
    self.outside = false
    return
  let dist = self.entity.aabb.distanceTo(self.entity.getTarget().aabb)
  var params: VariantParameterList
  self.entity.initParams(params)
  let d = descriptor.targetNearbySensor
  let insideRange = d.insideRange
  let outsideRange = d.outsideRange
  if not (dist >= insideRange) and not self.inside:
    discard descriptor[].executeTrigger(self.entity, d.onInsideRange, params)
  if outsideRange < dist and not self.outside:
    discard descriptor[].executeTrigger(self.entity, descriptor.targetNearbySensor.onOutsideRange, params)
  self.unk4 = dist
  self.inside = not (dist >= insideRange)
  self.outside = outsideRange < dist
