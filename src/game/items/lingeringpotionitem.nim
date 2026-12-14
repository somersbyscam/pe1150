import api

proc construct(self: LingeringPotionItem, name: string, id: int32) {.impl: "lingeringpotionitem_construct".} =
  construct(PotionItem(self), name, id)
  for i in 0 ..< self.lingeringIcons.len:
    self.lingeringIcons[i] = initTextureUVCoordinateSet()

proc getPotionType(self: LingeringPotionItem): int32 {.impl: "lingeringpotionitem_getPotionType".} = 2

proc setIcon(self: LingeringPotionItem, name: string, index: int32): Item {.impl: "lingeringpotionitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  for i in 0'i32 ..< 0x19:
    self.lingeringIcons[i] = Item.getTextureUVCoordinateSet("potion_bottle_lingering", i)
  self

proc buildDescriptionName(self: LingeringPotionItem, inst: ItemInstance): string {.impl: "lingeringpotionitem_buildDescriptionName".} =
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  potion[].getName(PotionPotionType(2))

proc appendFormattedHovertext(self: LingeringPotionItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "lingeringpotionitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  potion[].appendFormattedPotionText(text, PotionPotionType(2), 1.0'f32)

proc getIcon(self: LingeringPotionItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "lingeringpotionitem_getIcon".} =
  let potion = Potion.getPotion(aux)
  addr self.lingeringIcons[potion[].getMobEffectId()]

proc use(self: LingeringPotionItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "lingeringpotionitem_use".} =
  player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  if not player.getLevel().isClientSide():
    let spawner = player.getLevel().getSpawner()
    let region = player.getRegion()
    let ident = initEntityDefinitionIdentifier(EntityType(0x400065))
    let thrown = spawner[].spawnProjectile(region, ident, player, player.getPos(), Vec3.ZERO)
    if not thrown.isNil:
      ThrownPotion(thrown).setLinger(true)
      thrown.setAuxValue(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
      thrown.setOwner(player.getUniqueID())
  player.swing()
  player.useItem(inst)
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(4))
  addr inst

proc isThrowable(self: LingeringPotionItem): bool {.impl: "lingeringpotionitem_isThrowable".} = true

proc dispense(self: LingeringPotionItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "lingeringpotionitem_dispense".} =
  let dir = Vec3(x: float32(Facing.STEP_X[face]), y: float32(Facing.STEP_Y[face]) + 0.10000000149011612'f32,
    z: float32(Facing.STEP_Z[face]))
  let spawner = region.getLevel2().getSpawner()
  let thrown = spawner[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x400065)), nil, pos, dir)
  if not thrown.isNil:
    ThrownPotion(thrown).setLinger(true)
    PotionItem(self).applyEffect(ThrownPotion(thrown), container.getItem(slot))
    container.removeItem(slot, 1)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3ea), pos, 0x13332, nil)
  not thrown.isNil

proc destruct(self: LingeringPotionItem) {.impl: "lingeringpotionitem_destruct".} = Item_destruct(self)
