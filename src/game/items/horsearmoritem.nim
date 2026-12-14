import api

proc hasCustomColor(self: HorseArmorItem, inst: ItemInstance): bool {.impl: "horsearmoritem_hasCustomColor".} =
  if int32(self.tier) != 1 or not inst.hasUserData():
    return false
  inst.getUserData().contains("customColor")

proc getColor(self: HorseArmorItem, inst: ItemInstance): Color {.impl: "horsearmoritem_getColor".} =
  if int32(self.tier) == 1:
    if inst.hasUserData():
      let data = inst.getUserData()
      if data.contains("customColor"):
        let c = cast[uint32](data.getInt("customColor"))
        return Color(r: float32((c shr 16) and 0xff) * 0.003921568859368563'f32, g: float32((c shr 8) and 0xff) * 0.003921568859368563'f32,
          b: float32(c and 0xff) * 0.003921568859368563'f32, a: 1.0'f32)
    return Color(r: 0.6274510025978088'f32, g: 0.3960784673690796'f32, b: 0.250980406999588'f32, a: 1.0'f32)
  Color.WHITE

proc clearColor(self: HorseArmorItem, inst: var ItemInstance) {.impl: "horsearmoritem_clearColor".} =
  if inst.hasUserData():
    inst.getUserData().remove("customColor")

proc setColor(self: HorseArmorItem, inst: var ItemInstance, color: Color) {.impl: "horsearmoritem_setColor".} =
  if not inst.hasUserData():
    inst.setUserData(newCompoundTag())
  inst.getUserData().putInt("customColor", color.toARGB())

proc isTintable(self: HorseArmorItem): bool {.impl: "horsearmoritem_isTintable".} = int32(self.tier) == 1

proc construct(self: HorseArmorItem, name: string, id: int32, unk: int32, tier: HorseArmorItemHorseArmorTier) {.impl: "horsearmoritem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.unk70 = 1
  self.unk74 = unk
  self.maxStackSize = 1
  self.tier = tier

proc getArmorValue(self: HorseArmorItem): int32 {.impl: "horsearmoritem_getArmorValue".} =
  HorseArmorItem.mHealthPerTier[int32(self.tier)]

proc dispense(self: HorseArmorItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "horsearmoritem_dispense".} =
  let bp = initBlockPos(pos)
  let lo = initVec3(bp)
  let base = initVec3(bp)
  let hi = Vec3(x: Vec3.ONE.x + base.x, y: Vec3.ONE.y + base.y, z: Vec3.ONE.z + base.z)
  let found = region.getEntities(EntityType(0x100), initAABB(lo, hi), nil)
  for e in found[]:
    let stack = container.getItem(slot)

    if (int32(e.getEntityTypeId()) == 0x205317 or e.hasCategory(EntityCategory(1))) and stack.item.isArmor():
      region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
      container.removeItem(slot, 1)
      return true
  false

proc appendFormattedHovertext(self: HorseArmorItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "horsearmoritem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  if self.hasCustomColor(inst):
    text.add("\n\n" & I18n.get("item.dyed"))

proc getTier(self: HorseArmorItem): HorseArmorItemHorseArmorTier {.impl: "horsearmoritem_getTier".} = self.tier

proc destruct(self: HorseArmorItem) {.impl: "horsearmoritem_destruct".} = Item_destruct(self)
