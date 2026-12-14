import api, itemutil

proc uniqueAuxValues(self: PotionItem): bool {.impl: "potionitem_uniqueAuxValues".} = true

proc construct(self: PotionItem, name: string, id: int32) {.impl: "potionitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.icons.len:
    self.icons[i] = initTextureUVCoordinateSet()
  discard self.setMaxStackSize(1)
  discard self.setMaxDamage(0)
  discard self.setStackedByData(true)
  discard self.setUseAnimation(UseAnimation(2))
  discard self.setMaxUseDuration(0x20)

proc getPotionType(self: PotionItem): int32 {.impl: "potionitem_getPotionType".} = 0

proc setIcon(self: PotionItem, name: string, index: int32): Item {.impl: "potionitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  for i in 0'i32 ..< 0x19:
    self.icons[i] = Item.getTextureUVCoordinateSet("potion_bottle_drinkable", i)
  self

proc buildDescriptionName(self: PotionItem, inst: ItemInstance): string {.impl: "potionitem_buildDescriptionName".} =
  var potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if potion == nil:
    potion = Potion.getPotion(0)
    if potion == nil:
      return Util.EMPTY_STRING
  potion[].getName(PotionPotionType(0))

proc appendFormattedHovertext(self: PotionItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "potionitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if potion != nil:
    Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))[].appendFormattedPotionText(text, PotionPotionType(0), 1.0'f32)

proc buildEffectDescriptionName(self: PotionItem, inst: ItemInstance): string {.impl: "potionitem_buildEffectDescriptionName".} =
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  var kind = 0'i32
  if inst.item == Item.mSplash_potion:
    kind = 1
  elif inst.item == Item.mLingering_potion:
    kind = 2
  result = ""
  if potion != nil:
    result = formatGray & potion[].getPotentencyDescription(PotionPotionType(kind), 1.0'f32) & formatReset

proc getIcon(self: PotionItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "potionitem_getIcon".} =
  let potion = Potion.getPotion(aux)
  if potion == nil:
    return addr self.icons[0]
  addr self.icons[potion[].getMobEffectId()]

proc use(self: PotionItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "potionitem_use".} =
  player.startUsingItem(inst, self.maxUseDuration)
  addr inst

proc useTimeDepleted(self: PotionItem, inst: var ItemInstance, level: Level, player: Player) {.impl: "potionitem_useTimeDepleted".} =
  if not level.isClientSide():
    let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
    if potion != nil:
      if potion[].getMobEffectId() > 0:
        player.addEffect(potion[].getMobEffect()[])
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(3))
  player.useItem(inst)
  var bottle = initItemInstance(Item.mGlass_bottle)
  if not player.getSupplies().add(bottle, true):
    if inst.count == 0:
      discard inst.assign(bottle)
    else:
      player.drop(bottle, false)

proc isValidAuxValue(self: PotionItem, aux: int32): bool {.impl: "potionitem_isValidAuxValue".} =
  Potion.getPotion(aux) != nil

proc applyEffect(self: PotionItem, potion: ThrownPotion, inst: ItemInstance) {.impl: "potionitem_applyEffect".} =
  if potion != nil and inst.valid and inst.item != nil and not inst.isNull():
    potion.setAuxValue(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))

proc getEffectId(self: PotionItem, inst: ItemInstance): int32 {.impl: "potionitem_getEffectId".} =
  let potion = Potion.getPotion(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  if potion == nil:
    return 0
  potion[].getMobEffectId()

proc isGlint(self: PotionItem, inst: ItemInstance): bool {.impl: "potionitem_isGlint".} = self.getEffectId(inst) > 0

proc destruct(self: PotionItem) {.impl: "potionitem_destruct".} = Item_destruct(self)
