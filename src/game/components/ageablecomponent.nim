import api

proc construct(self: var AgeableComponent, entity: Entity) {.impl: "ageablecomponent_construct".} =
  self.entity = entity
  self.age = low(int32)

proc initFromDefinition(self: var AgeableComponent) {.impl: "ageablecomponent_initFromDefinition".} =
  let duration = self.entity.description.ageable.duration
  let start = ftoi(-20'f32 * duration)
  var age = self.age
  if self.age < start:
    age = start
  self.age = age
  self.entity.setStatusFlag(EntityFlags(0xb), zfEq(-1'f32, duration) or age < 0)

proc getAge(self: var AgeableComponent): int32 {.impl: "ageablecomponent_getAge".} = self.age

proc setAge(self: var AgeableComponent, age: int32) {.impl: "ageablecomponent_setAge".} =
  let entity = self.entity
  if age < 0 or -1 < self.age:
    if age < 0 and -1 < self.age:
      entity.setStatusFlag(EntityFlags(0xb), true)
  else:
    let description = entity.description
    let duration = description.ageable.duration
    entity.setStatusFlag(EntityFlags(0xb), zfEq(-1'f32, duration))
    if zfNe(-1'f32, duration):
      var params: VariantParameterList
      self.entity.initParams(params)
      discard description[].executeTrigger(self.entity, description.ageable.growUp, params)
  self.age = age

proc addAdditionalSaveData(self: var AgeableComponent, tag: CompoundTag) {.impl: "ageablecomponent_addAdditionalSaveData".} =
  tag.putInt("Age", self.age)

proc readAdditionalSaveData(self: var AgeableComponent, tag: CompoundTag) {.impl: "ageablecomponent_readAdditionalSaveData".} =
  self.setAge(tag.getInt("Age"))

proc tick(self: var AgeableComponent) {.impl: "ageablecomponent_tick".} =
  var age = self.age
  if age < 0:
    age = age + 1
  else:
    if age < 1:
      return
    age = age - 1
  self.setAge(age)

proc getInteraction(self: var AgeableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "ageablecomponent_getInteraction".} =
  let item = player.getSelectedItem()
  if item.valid and item.item != nil and not item[].isNull() and not self.entity.isAngry():
    let ageable = self.entity.description.ageable
    if zfNe(-1'f32, ageable.duration):

      for feed in ageable.feedItems:
        if feed.item == item.item:
          if interaction.shouldCapture():
            let duration = ageable.duration
            let growth = feed.growth
            let component = addr self
            interaction.capture(proc () {.closure, raises: [].} =
              var used = initItemInstance(player.getSelectedItem()[])
              let slot = player.getSupplies().getSelectedSlot()
              player.useItem(used)
              player.setSelectedItem(used)
              player.sendInventorySlot(slot.slot)
              let age = component.age
              let sign = if age > 0: -1'f32 else: 1'f32
              let delta = ftoi(duration * 20'f32 * sign * growth)
              component[].setAge(delta +% age)
              component.entity.getLevel().broadcastEntityEvent(component.entity, EntityEvent(0x3c), 0)
            )
          interaction.setInteractText("action.interact.feed")
          return true
  false

proc isBaby(self: AgeableComponent): bool {.impl: "ageablecomponent_isBaby".} = self.age < 0
