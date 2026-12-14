import api

proc construct(self: FishingRodItem, name: string, id: int32) {.impl: "fishingroditem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.icons[0] = initTextureUVCoordinateSet()
  self.icons[1] = initTextureUVCoordinateSet()
  self.maxStackSize = 1
  discard self.setMaxDamage(0x180)
  self.frameCount = 0
  self.animatesInToolbar = false

proc setIcon(self: FishingRodItem, name: string, index: int32): Item {.impl: "fishingroditem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.frameCount = 2
  self.icons[0] = Item.getTextureUVCoordinateSet("fishing_rod", 0)
  self.icons[1] = Item.getTextureUVCoordinateSet("fishing_rod", 1)
  self

proc use(self: FishingRodItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "fishingroditem_use".} =
  if player.unk1d4 != nil:
    inst.hurtAndBreak(int32(player.unk1d4.retrieve()), player)
    player.unk1d4 = nil
    if not player.isLocalPlayer():
      let slot = player.getSupplies().getSelectedSlot()
      let packet = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: initItemInstance(inst), slot: slot.slot)
      player.getRegion().getLevel2().getPacketSender().send(player.clientId, packet)
  else:
    if not player.getLevel().isClientSide():
      let spawner = player.getLevel().getSpawner()
      let region = player.getRegion()
      let identifier = initEntityDefinitionIdentifier(EntityType(0x4d))
      let attach = player.getAttachPos(EntityLocation(4))
      let pos = Vec3(x: player.velocity.x + attach.x, y: player.velocity.y + attach.y, z: player.velocity.z + attach.z)
      let direction = Vec3.directionFromRotation(player.getRotation())
      let hook = spawner[].spawnProjectile(region, identifier, player, pos, direction)
      if hook != nil:
        player.unk1d4 = cast[FishingHook](hook)
    player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  player.swing()
  addr inst

proc getAnimationFrameFor(self: FishingRodItem, mob: Mob): int32 {.impl: "fishingroditem_getAnimationFrameFor".} =
  int32(mob.unk1d4 != nil)

proc getEnchantSlot(self: FishingRodItem): int32 {.impl: "fishingroditem_getEnchantSlot".} = 0x1000

proc getEnchantValue(self: FishingRodItem): int32 {.impl: "fishingroditem_getEnchantValue".} = 1

proc mineBlock(self: FishingRodItem, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "fishingroditem_mineBlock".} = true

proc hurtEnemy(self: FishingRodItem, inst: var ItemInstance, target: Mob, attacker: Mob) {.impl: "fishingroditem_hurtEnemy".} = discard

proc destruct(self: FishingRodItem) {.impl: "fishingroditem_destruct".} = Item_destruct(self)

proc isHandEquipped(self: FishingRodItem): bool {.impl: "fishingroditem_isHandEquipped".} = true

proc requiresInteract(self: FishingRodItem): bool {.impl: "fishingroditem_requiresInteract".} = true

proc getInteractText(self: FishingRodItem, player: Player): string {.impl: "fishingroditem_getInteractText".} =
  I18n.get("action.interact.fishing")

proc getIcon(self: FishingRodItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "fishingroditem_getIcon".} = addr self.icons[frame]

proc isMirroredArt(self: FishingRodItem): bool {.impl: "fishingroditem_isMirroredArt".} = true
