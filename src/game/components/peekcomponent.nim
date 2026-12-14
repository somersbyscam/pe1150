import api
import game/components/componentstypes

proc construct(self: var PeekComponent, entity: Entity) {.impl: "peekcomponent_construct".} =
  self.unk0 = 0
  self.unk4 = false
  self.entity = entity

proc tick(self: var PeekComponent) {.impl: "peekcomponent_tick".} =
  if self.entity.getLevel().isClientSide():
    return
  let desc = self.entity.description
  var params: VariantParameterList
  params.setParameter("self", self.entity)
  if self.entity.getTarget() != nil:
    params.setParameter("target", self.entity.getTarget())
  let target = self.entity.getTarget()
  if target == nil and self.unk0 < 1 and self.entity.random.genrand_int32() mod 40 == 0:
    self.unk0 = int32(self.entity.random.genrand_int32() mod 3) * 20 + 20
    setIntData(self.entity.entityData, 0x40, 0x1e)
    discard self.entity.description[].executeTrigger(self.entity, desc.peek.onOpen, params)
    let entity = self.entity
    entity.playSynchronizedSound(LevelSoundEvent(0x5a), entity.getPos(), -1, false)
  var remaining = self.unk0
  if 0 < remaining:
    remaining = remaining - 1
    self.unk0 = remaining
  if target == nil and remaining == 0 and self.entity.entityData.getInt(0x40) != 0:
    setIntData(self.entity.entityData, 0x40, 0)
    discard self.entity.description[].executeTrigger(self.entity, desc.peek.onClose, params)
    let entity = self.entity
    entity.playSynchronizedSound(LevelSoundEvent(0x5b), entity.getPos(), -1, false)
  if target != nil and not self.unk4:
    setIntData(self.entity.entityData, 0x40, 100)
    discard self.entity.description[].executeTrigger(self.entity, desc.peek.onTargetOpen, params)
    let entity = self.entity
    entity.playSynchronizedSound(LevelSoundEvent(0x5a), entity.getPos(), -1, false)
  self.unk4 = target != nil

proc initFromDefinition(T: typedesc[PeekComponent]) {.impl: "peekcomponent_initFromDefinition".} = discard
