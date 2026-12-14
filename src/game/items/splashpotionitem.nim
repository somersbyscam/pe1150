import api

proc construct(self: SplashPotionItem, name: string, id: int32) {.impl: "splashpotionitem_construct".} =
  construct(PotionItem(self), name, id)
  for i in 0 ..< self.splashIcons.len:
    self.splashIcons[i] = initTextureUVCoordinateSet()

proc getPotionType(self: SplashPotionItem): int32 {.impl: "splashpotionitem_getPotionType".} = 1

proc setIcon(self: SplashPotionItem, name: string, index: int32): Item {.impl: "splashpotionitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  for i in 0'i32 ..< 0x19:
    self.splashIcons[i] = Item.getTextureUVCoordinateSet("potion_bottle_splash", i)
  self

proc buildDescriptionName(self: SplashPotionItem, inst: ItemInstance): string {.impl: "splashpotionitem_buildDescriptionName".} =
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if potion == nil:
    return I18n.get("potion.empty")
  potion[].getName(PotionPotionType(1))

proc appendFormattedHovertext(self: SplashPotionItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "splashpotionitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if potion != nil:
    potion[].appendFormattedPotionText(text, PotionPotionType(1), 1.0'f32)

proc getIcon(self: SplashPotionItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "splashpotionitem_getIcon".} =
  let potion = Potion.getPotion(aux)
  var i = 0'i32
  if potion != nil:
    i = potion[].getMobEffectId()
  addr self.splashIcons[i]

proc use(self: SplashPotionItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "splashpotionitem_use".} =
  player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  if not player.getLevel().isClientSide():
    let spawner = player.getLevel().getSpawner()
    let region = player.getRegion()
    let ident = initEntityDefinitionIdentifier(EntityType(0x400056))
    let thrown = spawner[].spawnProjectile(region, ident, player, player.getPos(), Vec3.ZERO)
    if not thrown.isNil:
      PotionItem(self).applyEffect(ThrownPotion(thrown), inst)
      thrown.setOwner(player.getUniqueID())
      if thrown.getProjectileComponent() != nil:
        thrown.getProjectileComponent().unk188 = true
  player.swing()
  player.useItem(inst)
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(4))
  addr inst

proc isThrowable(self: SplashPotionItem): bool {.impl: "splashpotionitem_isThrowable".} = true

proc dispense(self: SplashPotionItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "splashpotionitem_dispense".} =
  let dir = Vec3(x: float32(Facing.STEP_X[face]), y: float32(Facing.STEP_Y[face]) + 0.10000000149011612'f32,
    z: float32(Facing.STEP_Z[face]))
  let spawner = region.getLevel2().getSpawner()
  let thrown = spawner[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x400056)), nil, pos, dir)
  if not thrown.isNil:
    PotionItem(self).applyEffect(ThrownPotion(thrown), container.getItem(slot))
    container.removeItem(slot, 1)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3ea), pos, 0x13332, nil)
  not thrown.isNil

proc destruct(self: SplashPotionItem) {.impl: "splashpotionitem_destruct".} = Item_destruct(self)
