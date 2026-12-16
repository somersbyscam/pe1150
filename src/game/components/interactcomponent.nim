import api

proc construct(self: var InteractComponent, entity: Entity) {.impl: "interactcomponent_construct".} =
  self.entity = entity
  self.cooldown = 0

proc initFromDefinition(T: typedesc[InteractComponent]) {.impl: "interactcomponent_initFromDefinition".} = discard

proc tick(self: var InteractComponent) {.impl: "interactcomponent_tick".} =
  if self.cooldown > 0:
    dec self.cooldown

proc getInteraction(self: var InteractComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "interactcomponent_getInteraction".} =
  let desc = self.entity.description.interact
  for def in desc.interactions:
    if self.runInteraction(def, player, interaction):
      if self.entity.getEntityTypeId() == 0x30b2c:
        let packet = newEventPacket(player, self.entity, MinecraftEventingInteractionType(3))
        player.sendEventPacket(packet)
      interaction.setInteractText(def.interactText)
      return true
  false

proc rand01(rng: var Random): float32 {.inline.} =
  float32(float64(rng.genrand_int32()) * 2.3283064365386963e-10)

proc randNeg01(rng: var Random): float32 {.inline.} =
  float32((0.0 - float64(rng.genrand_int32())) * 2.3283064365386963e-10)

proc interact(component: ptr InteractComponent, player: Player, def: Interaction, params: VariantParameterList) =
  var item = initItemInstance(player.getSelectedItem()[])
  if def.swing:
    player.swing()
    let dimension = player.getRegion().getDimension()
    let packet = AnimatePacket(unk4: 2, unk8: 1, runtimeId: player.getRuntimeID(), action: 1, data: 0'f32)
    dimension.sendPacketForEntity(player, packet, nil)
  let typeId = component.entity.getEntityTypeId()
  if def.useItem and item.valid and item.item != nil and not item.isNull():
    if item.item == Item.mBucket and (typeId == 0x1310 or typeId == 0x130b):
      let packet = newEventPacket(player, component.entity, MinecraftEventingInteractionType(6))
      player.sendEventPacket(packet)
    player.useItem(item)
    replaceCurrentItem(player, item)
  if def.hurtItem > 0 and item.valid and item.item != nil and not item.isNull():
    var handled = false
    if item.item == Item.mShears:
      let sheared = component.entity.getStatusFlag(EntityFlags(0x1d))
      if typeId == 0x130d and not sheared:
        let packet = newEventPacket(player, component.entity, MinecraftEventingInteractionType(5))
        player.sendEventPacket(packet)
        handled = true
    if not handled and typeId == 0xb21 and item.item == Item.mFlintAndSteel:
      let packet = newEventPacket(player, component.entity, MinecraftEventingInteractionType(9))
      player.sendEventPacket(packet)
    item.hurtAndBreak(def.hurtItem, player)
    replaceCurrentItem(player, item)
  if def.transformToItem.id != 0:
    var transformed = initItemInstance(def.transformToItem.id, 1, def.transformToItem.aux)
    if item.count == 0 and player.getSelectedItem().count == 0:
      item = transformed
      replaceCurrentItem(player, transformed)
    else:
      addItem(player, transformed)
  if def.addItemsTable.len != 0:
    let table = component.entity.getLevel().getLootTables().lookupByName(def.addItemsTable,
      component.entity.getLevel().getServerResourcePackManager())
    if table != nil:

      var builder = initLootTableContextBuilder(component.entity.getLevel())
      builder.withThisEntity(component.entity)
      var context = builder.create()
      var items = table.getRandomItems(component.entity.random, context)
      for i in 0 ..< items.len:
        addItem(player, items[i])
  if def.spawnItemsTable.len != 0:
    let table = component.entity.getLevel().getLootTables().lookupByName(def.spawnItemsTable,
      component.entity.getLevel().getServerResourcePackManager())
    if table != nil:
      var builder = initLootTableContextBuilder(component.entity.getLevel())
      builder.withThisEntity(component.entity)
      var context = builder.create()
      let items = table.getRandomItems(component.entity.random, context)
      for it in items:
        let dropped = component.entity.spawnAtLocation(it, 1'f32)
        if dropped != nil:
          var r = rand01(component.entity.random)
          dropped.velocity.y = r * 0.05'f32 + dropped.velocity.y
          r = rand01(component.entity.random)
          var n = randNeg01(component.entity.random)
          dropped.velocity.x = (n + r) * 0.1'f32 + dropped.velocity.x
          r = rand01(component.entity.random)
          n = randNeg01(component.entity.random)
          dropped.velocity.z = (n + r) * 0.1'f32 + dropped.velocity.z
  for sound in def.playSounds:
    let level = component.entity.getLevel()
    let region = component.entity.getRegion()
    let pos = component.entity.getAttachPos(EntityLocation(1))
    level.broadcastSoundEvent(region, sound, pos, -1, EntityType(1), false, false)
  if def.cooldown > 0:
    component.cooldown = cast[int16](uint16(cast[uint32](def.cooldown) and 0xffff'u32))
  let entity = component.entity
  entity.description[].forceExecuteTrigger(entity, def.onInteract, params)

proc runInteraction(self: var InteractComponent, def: Interaction, player: Player, interaction: var EntityInteraction): bool {.impl: "interactcomponent_runInteraction".} =
  if def.cooldown >= 1 and self.cooldown >= 1:
    return false
  var params: VariantParameterList
  params.setPlayerParameter("player", player)
  params.setParameter("self", self.entity)
  params.setPlayerParameter("other", player)
  if self.entity.getTarget() != nil:
    params.setParameter("target", self.entity.getTarget())
  if not def.onInteract.canTrigger(self.entity, params):
    return false
  if interaction.shouldCapture():
    let component = addr self
    let captured = def
    let capturedParams = params
    interaction.capture(proc () {.closure, raises: [].} =
      interact(component, player, captured, capturedParams)
    )
  true
