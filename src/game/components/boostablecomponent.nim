import api
import game/components/componentstypes

proc construct(self: var BoostableComponent, mob: Mob) {.impl: "boostablecomponent_construct".} =
  self.mob = mob
  self.isBoosting = false
  self.speedMultiplier = 1.0

proc initFromDefinition(self: var BoostableComponent) {.impl: "boostablecomponent_initFromDefinition".} =
  let d = self.mob.description.boostable
  self.boostDuration = truncInt32(d.duration * 20'f32)
  self.speedMultiplier = d.unk18

proc tick(self: var BoostableComponent) {.impl: "boostablecomponent_tick".} =
  if self.isBoosting:
    let elapsed = self.unk8
    self.unk8 = elapsed +% 1
    if self.boostDuration < elapsed:
      self.isBoosting = false
      self.mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).removeModifier(
        BoostableComponent.SPEED_MODIFIER_BOOSTING)
      for rider in self.mob.riders:
        if rider.hasCategory(EntityCategory(1)):
          Player(rider.get).setFieldOfViewModifier(1'f32)
  self.mob.setSprinting(self.isBoosting)

proc onItemInteract(self: var BoostableComponent, item: var ItemInstance, player: Player): bool {.impl: "boostablecomponent_onItemInteract".} =
  if player.isRiding() and not self.isBoosting:
    for b in self.mob.description.boostable.boostItems:
      if b.item == item.item:
        self.boost(player)
        self.useItem(item, player)
        return true
  false

proc isBoosting(self: BoostableComponent): bool {.impl: "boostablecomponent_isBoosting".} = self.isBoosting

proc canUseItem(self: var BoostableComponent, item: var ItemInstance): bool {.impl: "boostablecomponent_canUseItem".} =
  for b in self.mob.description.boostable.boostItems:
    if b.item == item.item:
      return true
  false

proc boost(self: var BoostableComponent, player: Player) {.impl: "boostablecomponent_boost".} =
  self.isBoosting = true
  self.unk8 = 0
  player.setFieldOfViewModifier(self.speedMultiplier)
  self.mob.playSynchronizedSound(LevelSoundEvent(0x13), self.mob.getAttachPos(EntityLocation(3)), -1, false)
  if not self.mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).hasModifier(
      BoostableComponent.SPEED_MODIFIER_BOOSTING):
    self.mob.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).addModifier(
      BoostableComponent.SPEED_MODIFIER_BOOSTING)

proc useItem(self: var BoostableComponent, item: var ItemInstance, player: Player) {.impl: "boostablecomponent_useItem".} =
  for b in self.mob.description.boostable.boostItems:
    if b.item == item.item:
      item.hurtAndBreak(b.damage, Entity(player))
      if cast[uint8](item.count) == 0 and b.replaceItem != nil:
        var replacement = initItemInstance(b.replaceItem)
        if item.hasUserData():
          replacement.setUserData(item.getUserData().clone())
        discard item.assign(replacement)
      if player.isLocalPlayer():
        return
      let slot = player.getSupplies().getSelectedSlot().slot
      var copy: ItemInstance
      construct(copy, item)
      let packet = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: copy, slot: slot)
      player.getRegion().getLevel2().getPacketSender().send(player.clientId, packet)
      return

proc itemUseText(self: var BoostableComponent, player: Player, text: var string): bool {.impl: "boostablecomponent_itemUseText".} =
  if self.isBoosting:
    return false
  text = I18n.get("action.interact.boost")
  true

proc removeRider(self: var BoostableComponent, player: Player) {.impl: "boostablecomponent_removeRider".} =
  player.setFieldOfViewModifier(1'f32)
