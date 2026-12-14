import api

proc construct(self: var MountTamingComponent, entity: Entity) {.impl: "mounttamingcomponent_construct".} =
  self.entity = entity
  self.temper = -1
  self.unk8 = 60
  self.unkc = 0
  self.unk10 = 5

proc initFromDefinition(self: var MountTamingComponent) {.impl: "mounttamingcomponent_initFromDefinition".} =
  let desc = self.entity.description.tameMount
  if self.temper == -1:
    let span = cast[uint32](desc.maxTemper -% desc.minTemper)
    var roll = 0'u32
    if span != 0:
      roll = self.entity.random.genrand_int32() mod span
    self.temper = cast[int32](roll + cast[uint32](desc.minTemper))
  self.unk10 = desc.attemptTemperMod

proc getInteraction(self: var MountTamingComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "mounttamingcomponent_getInteraction".} =
  let entity = self.entity
  if entity.riders.len != 0:
    return false
  if entity.getRegion().getLevel2().isClientSide():
    return false
  let held = player.getSelectedItem()
  if not (held.valid and held.item != nil) or held[].isNull():
    return false
  let desc = entity.description.tameMount
  let comp = addr self

  for feedItem in desc.feedItems:
    if feedItem.item == held.item:
      if interaction.shouldCapture():
        let value = ftoi(feedItem.value)
        interaction.capture(proc () {.closure, raises: [].} =
          var eaten: ItemInstance
          construct(eaten, player.getSelectedItem()[])
          comp.temper = comp.temper +% value
          let slot = player.getSupplies().getSelectedSlot()
          comp.entity.feed(eaten.getId())
          player.useItem(eaten)
          player.setSelectedItem(eaten)
          player.sendInventorySlot(slot.slot))
      interaction.setInteractText(desc.feedText)
      return true
  for rejected in desc.autoRejectItems:
    if rejected == held.item:
      if interaction.shouldCapture():
        interaction.capture(proc () {.closure, raises: [].} =
          comp.entity.onFailedTame())
      interaction.setInteractText(desc.rideText)
      return true
  false

proc tick(self: var MountTamingComponent) {.impl: "mounttamingcomponent_tick".} =
  let entity = self.entity
  if entity.riders.len == 0:
    self.unkc = 0
    return
  if entity.isTame():
    return
  if not entity.riders[0].hasType(EntityType(0x13f)):
    return
  inc self.unkc
  if self.unk8 > self.unkc:
    return
  let desc = entity.description.tameMount
  let span = cast[uint32](desc.maxTemper -% desc.minTemper)
  var roll = 0'u32
  if span != 0:
    roll = entity.random.genrand_int32() mod span
  if cast[int32](roll + cast[uint32](desc.minTemper)) < self.temper:
    let rider = cast[Player](entity.riders[0])
    self.sendTameEvents(rider)
    entity.setOwner(rider.getUniqueID())
    self.becomeTame(true)
  else:
    self.temper = self.temper +% self.unk10
    entity.removeAllRiders(false, false)
    entity.onFailedTame()
    entity.getLevel().broadcastEntityEvent(entity, EntityEvent(6), 0)

proc tameWithOwner(self: var MountTamingComponent, player: Player, silent: bool) {.impl: "mounttamingcomponent_tameWithOwner".} =
  self.sendTameEvents(player)
  self.entity.setOwner(player.getUniqueID())
  self.becomeTame(silent)

proc addAdditionalSaveData(self: var MountTamingComponent, tag: CompoundTag) {.impl: "mounttamingcomponent_addAdditionalSaveData".} =
  tag.putInt("Temper", self.temper)

proc readAdditionalSaveData(self: var MountTamingComponent, tag: CompoundTag) {.impl: "mounttamingcomponent_readAdditionalSaveData".} =
  self.temper = tag.getInt("Temper")

proc sendTameEvents(self: MountTamingComponent, player: Player) {.impl: "mounttamingcomponent_sendTameEvents".} =
  let packet = newEventPacket(player, self.entity, MinecraftEventingInteractionType(2))
  player.sendEventPacket(packet)

proc becomeTame(self: var MountTamingComponent, silent: bool) {.impl: "mounttamingcomponent_becomeTame".} =
  let entity = self.entity
  entity.setPersistent()
  if silent:
    entity.getLevel().broadcastEntityEvent(entity, EntityEvent(7), 0)
    entity.spawnTamingParticles(true)
  entity.setStatusFlag(EntityFlags(0x1b), true)
  entity.onTame()
  var params: VariantParameterList
  entity.initParams(params)
  let d = entity.description
  discard d[].executeTrigger(entity, d.tameMount.tameEvent, params)
