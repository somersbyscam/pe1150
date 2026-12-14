import api
import game/blockentity/blockentitycontainer

proc customColorOf(argb: uint32): Color =
  let k = 0.003921569'f32
  Color(r: float32((argb shr 16) and 0xff) * k, g: float32((argb shr 8) and 0xff) * k, b: float32(argb and 0xff) * k, a: 1.0'f32)

proc construct(self: CauldronBlockEntity, pos: BlockPos) {.impl: "cauldronblockentity_construct".} =
  construct(BlockEntity(self), betCauldron, pos, "Cauldron")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctCauldron)
  self.container = owned
  self.potionId = -1
  self.unkb4 = false
  for i in 0 ..< 10:
    self.items[i] = initItemInstance()

proc destruct(self: CauldronBlockEntity) {.impl: "cauldronblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)

proc getItem(self: CauldronBlockEntity, slot: int32): var ItemInstance {.impl: "cauldronblockentity_getItem".} =
  self.items[slot]

proc setItem(self: CauldronBlockEntity, slot: int32, item: ItemInstance) {.impl: "cauldronblockentity_setItem".} =
  discard self.items[slot].assign(item)
  self.setChanged()
  self.container.setContainerChanged(slot)

proc removeItem(self: CauldronBlockEntity, slot: int32, count: int32) {.impl: "cauldronblockentity_removeItem".} =
  if self.items[slot].valid and self.items[slot].item != nil:
    if not self.items[slot].isNull():
      if count < int32(self.items[slot].count):
        self.items[slot].remove(count)
      else:
        self.items[slot].setNull()

proc getName(self: CauldronBlockEntity): string {.impl: "cauldronblockentity_getName".} =
  "item.cauldron.name"

proc getMaxStackSize(self: CauldronBlockEntity): int32 {.impl: "cauldronblockentity_getMaxStackSize".} =
  64

proc getContainerSize(self: CauldronBlockEntity): int32 {.impl: "cauldronblockentity_getContainerSize".} =
  10

proc startOpen(self: CauldronBlockEntity, player: Player) {.impl: "cauldronblockentity_startOpen".} =
  discard

proc stopOpen(self: CauldronBlockEntity, player: Player) {.impl: "cauldronblockentity_stopOpen".} =
  discard

proc load(self: CauldronBlockEntity, tag: CompoundTag) {.impl: "cauldronblockentity_load".} =
  BlockEntity_load(self, tag)
  self.items[0].setNull()
  self.items[1].setNull()
  self.items[2].setNull()
  let list = tag.getList("Items")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      let entry = list.get(i)
      if entry.getId() == tagCompound:
        let slot = CompoundTag(entry).getByte("Slot")
        if slot < 10:
          self.items[slot] = ItemInstance.fromTag(CompoundTag(entry))
      inc i
  self.potionId = int32(tag.getShort("PotionId"))
  if tag.getByte("IsSplash") == 0:
    self.potionType = int32(tag.getShort("PotionType"))
  else:
    self.potionType = 1
  self.unkb4 = tag.contains("CustomColor")
  if self.unkb4:
    self.unkb8 = tag.getInt("CustomColor")

proc save(self: CauldronBlockEntity, tag: CompoundTag): bool {.impl: "cauldronblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  let list = newListTag()
  for i in 0 ..< 10:
    if not self.items[i].isNull():
      let entry = self.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  tag.putShort("PotionId", cast[int16](self.potionId and 0xffff))
  tag.putShort("PotionType", cast[int16](self.potionType and 0xffff))
  if self.unkb4:
    tag.putInt("CustomColor", self.unkb8)
  true

proc isFinished(self: CauldronBlockEntity): bool {.impl: "cauldronblockentity_isFinished".} =
  true

proc tick(self: CauldronBlockEntity, region: BlockSource) {.impl: "cauldronblockentity_tick".} =
  BlockEntity_tick(self, region)

proc onChanged(self: CauldronBlockEntity, region: BlockSource) {.impl: "cauldronblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc getUpdatePacket(self: CauldronBlockEntity, region: BlockSource): Packet {.impl: "cauldronblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  if not self.save(tag):
    return nil
  BlockEntityDataPacket(unk4: 2, unk8: 1, pos: self.position, data: newCompoundTag(tag))

proc onUpdatePacket(self: CauldronBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "cauldronblockentity_onUpdatePacket".} =
  self.load(tag)

proc isSlotEmpty(self: CauldronBlockEntity, slot: int32): bool {.impl: "cauldronblockentity_isSlotEmpty".} =
  self.items[slot].isNull()

proc getColor(self: CauldronBlockEntity): Color {.impl: "cauldronblockentity_getColor".} =
  if self.potionId < 0:
    if not self.unkb4:
      return CauldronBlockEntity.WATER_COLOR
    return customColorOf(cast[uint32](self.unkb8))
  self.getPotionColor()

proc getPotionColor(self: CauldronBlockEntity): Color {.impl: "cauldronblockentity_getPotionColor".} =
  let potion = Potion.getPotion(self.potionId)
  var effects: seq[MobEffectInstance]
  if potion != nil:
    effects.add(potion[].getMobEffect()[])
  MobEffectInstance.getColorValue(effects)

proc getCustomColor(self: CauldronBlockEntity): Color {.impl: "cauldronblockentity_getCustomColor".} =
  if not self.unkb4:
    return Color.NIL
  customColorOf(cast[uint32](self.unkb8))

proc isSplashPotion(self: CauldronBlockEntity): bool {.impl: "cauldronblockentity_isSplashPotion".} =
  self.potionType == 1

proc isLingeringPotion(self: CauldronBlockEntity): bool {.impl: "cauldronblockentity_isLingeringPotion".} =
  self.potionType == 2

proc setPotionType(self: CauldronBlockEntity, potionType: int32) {.impl: "cauldronblockentity_setPotionType".} =
  self.potionType = potionType

proc getPotionType(self: CauldronBlockEntity): int32 {.impl: "cauldronblockentity_getPotionType".} =
  self.potionType

proc getMixDyeColor(self: CauldronBlockEntity): Color {.impl: "cauldronblockentity_getMixDyeColor".} =
  let k = 0.003921569'f32
  var r, g, b, a: float32
  if not self.unkb4:
    r = Color.BLACK.r
    g = Color.BLACK.g
    b = Color.BLACK.b
    a = Color.BLACK.a
  else:
    let argb = cast[uint32](self.unkb8)
    r = float32((argb shr 16) and 0xff) * k
    g = float32((argb shr 8) and 0xff) * k
    b = float32(argb and 0xff) * k
    a = 1.0'f32
  var count = int32(self.unkb4)
  for slot in 2'i32 .. 9'i32:
    let item = self.getItem(slot)
    if item.valid and item.item != nil:
      if not item.isNull():
        if item.getId() == int32(Item.mDye_powder.id):
          let rgb = cast[uint32](DyePowderItem.COLOR_RGB[int(int16(item.getAuxValue()))])
          let weight = float32(item.count) * k
          r = r + float32((rgb shr 16) and 0xff) * weight
          g = g + float32((rgb shr 8) and 0xff) * weight
          b = b + weight * float32(rgb and 0xff)
          count += int32(item.count)
  if count < 1:
    return CauldronBlockEntity.WATER_COLOR
  let scale = 1.0'f32 / float32(count)
  Color(r: r * scale, g: g * scale, b: b * scale, a: a)

proc mixDyes(self: CauldronBlockEntity) {.impl: "cauldronblockentity_mixDyes".} =
  let mixed = self.getMixDyeColor()
  if zfEq(mixed.r, 0.0'f32) and zfEq(mixed.g, 0.0'f32) and zfEq(mixed.b, 0.0'f32) and zfEq(mixed.a, 0.0'f32):
    self.unkb4 = false
  else:
    self.unkb4 = true
    self.unkb8 = mixed.toARGB()
  self.setChanged()
  for slot in 2'i32 .. 9'i32:
    self.setItem(slot, ItemInstance.EMPTY_ITEM)

proc setCustomColor(self: CauldronBlockEntity, color: Color) {.impl: "cauldronblockentity_setCustomColor".} =
  if zfEq(color.r, 0.0'f32) and zfEq(color.g, 0.0'f32) and zfEq(color.b, 0.0'f32) and zfEq(color.a, 0.0'f32):
    self.unkb4 = false
  else:
    self.unkb4 = true
    self.unkb8 = color.toARGB()
  self.setChanged()
