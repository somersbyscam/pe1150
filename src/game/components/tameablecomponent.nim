import api
import game/components/componentstypes

proc construct(self: TameableComponent, entity: Entity) {.impl: "tameablecomponent_construct".} = self.entity = entity

proc initFromDefinition(self: TameableComponent) {.impl: "tameablecomponent_initFromDefinition".} =
  let d = self.entity.description.tameable
  var v = if d.probability <= 1'f32: d.probability else: 1'f32
  if v <= 0'f32:
    v = 0'f32
  self.probability = v
  self.tameItems = d.tameItems

proc canTame(self: TameableComponent, item: ItemInstance): bool {.impl: "tameablecomponent_canTame".} =
  if not item.valid or item.item == nil or item.isNull():
    return false
  unowned(item.item) in self.tameItems

proc sendTameEvents(self: TameableComponent, player: Player) {.impl: "tameablecomponent_sendTameEvents".} =
  let packet = newEventPacket(player, self.entity, MinecraftEventingInteractionType(2))
  player.sendEventPacket(packet)

proc becomeTame(self: TameableComponent) {.impl: "tameablecomponent_becomeTame".} =
  self.entity.setPersistent()
  self.entity.getLevel().broadcastEntityEvent(self.entity, EntityEvent(7), 0)
  self.entity.setStatusFlag(EntityFlags(0x1b), true)
  self.entity.onTame()
  var params: VariantParameterList
  self.entity.initParams(params)
  let d = self.entity.description
  discard d[].executeTrigger(self.entity, d.tameable.tameEvent, params)

proc getInteraction(self: TameableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "tameablecomponent_getInteraction".} =
  let self {.cursor.} = self
  if self.entity.isTame():
    return false
  let held = player.getSelectedItem()
  if not held.valid:
    return false
  if held.item == nil:
    return false
  if held[].isNull():
    return false
  if unowned(held.item) notin self.tameItems:
    return false
  if interaction.shouldCapture():
    interaction.capture(proc () {.closure, raises: [].} =
      var eaten: ItemInstance
      construct(eaten, player.getSelectedItem()[])
      self.entity.feed(eaten.getId())
      if not player.abilities.getBool(Abilities.INSTABUILD):
        let slot = player.getSupplies().getSelectedSlot()
        player.useItem(eaten)
        player.setSelectedItem(eaten)
        player.sendInventorySlot(slot.slot)
      let roll = float32(float64(self.entity.random.genrand_int32()) * 2.3283064365386963e-10)
      if not (roll >= self.probability):
        self.entity.setOwner(player.getUniqueID())
        self.sendTameEvents(player)
        self.becomeTame()
      else:
        self.entity.getLevel().broadcastEntityEvent(self.entity, EntityEvent(6), 0))
  interaction.setInteractText("action.interact.tame")
  true
