import api
import game/components/componentstypes

proc construct(self: var ScaleByAgeComponent, entity: Entity) {.impl: "scalebyagecomponent_construct".} = self.entity = entity

proc initFromDefinition(self: var ScaleByAgeComponent) {.impl: "scalebyagecomponent_initFromDefinition".} =
  let d = self.entity.description.scaleByAge
  self.startScale = d.startScale
  self.endScale = d.endScale

proc tick(self: var ScaleByAgeComponent) {.impl: "scalebyagecomponent_tick".} =
  if self.entity.getAgeableComponent() != nil:
    let comp = self.entity.getAgeableComponent()
    var scale: float32
    if comp == nil:
      scale = self.endScale
    else:
      scale = self.entity.description.ageable.duration * 20'f32
      let age = comp[].getAge()
      scale = (self.endScale - self.startScale) * (float32(age) / scale + 1'f32) + self.startScale
    self.entity.entityData.setFloatData(0x27'u16, scale)
    let width = self.entity.getEntityData().getFloat(0x36'u16)
    let height = self.entity.getEntityData().getFloat(0x37'u16)
    self.entity.setSize(width, height)

proc getScale(self: ScaleByAgeComponent): float32 {.impl: "scalebyagecomponent_getScale".} =
  let comp = self.entity.getAgeableComponent()
  if comp == nil:
    self.endScale
  else:
    let ticks = self.entity.description.ageable.duration * 20'f32
    let age = comp[].getAge()
    (self.endScale - self.startScale) * (float32(age) / ticks + 1'f32) + self.startScale
