import api, itemutil

proc construct(self: ArrowItem, name: string, id: int32) {.impl: "arrowitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.tippedIcons.len:
    self.tippedIcons[i] = initTextureUVCoordinateSet()
  self.stackedByData = true

proc setIcon(self: ArrowItem, name: string, index: int32): Item {.impl: "arrowitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  for i in 0'i32 ..< 0x19:
    self.tippedIcons[i] = Item.getTextureUVCoordinateSet("tipped_arrow", i)
  self

proc dispense(self: ArrowItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "arrowitem_dispense".} =
  let dir = Vec3(x: float32(Facing.STEP_X[face]), y: float32(Facing.STEP_Y[face]) + 0.10000000149011612'f32,
    z: float32(Facing.STEP_Z[face]))
  let spawner = region.getLevel2().getSpawner()
  let arrow = spawner[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x400050)), nil, pos, dir)
  if not arrow.isNil:
    self.applyEffect(Arrow(arrow), container.getItem(slot))
    container.removeItem(slot, 1)
    region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3ea), pos, 0x13332, nil)
  not arrow.isNil

proc applyEffect(self: ArrowItem, arrow: Arrow, inst: ItemInstance) {.impl: "arrowitem_applyEffect".} =
  if inst.valid and inst.item != nil and not inst.isNull() and inst.item == Item.mArrow:
    if cast[int16](uint16(inst.getAuxValue() and 0xffff)) > 0:
      let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
      arrow.addMobEffect(self.getMobEffect(aux - 1))
      arrow.setAuxValue(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))

proc buildDescriptionName(self: ArrowItem, inst: ItemInstance): string {.impl: "arrowitem_buildDescriptionName".} =
  let aux = cast[int16](uint16(inst.getAuxValue() and 0xffff))
  if aux == 0:
    return Item_buildDescriptionName(self, inst)
  let id = int32(cast[int16](uint16((int32(aux) - 1) and 0xffff)))
  var key = Potion.getPotion(id)[].getDescriptionId()
  if key.len == 0:
    key = Potion.getPotion(id)[].getPrefix()
  if key.len == 0:
    key = "empty"
  I18n.get("tipped_arrow.effect." & key)

proc appendFormattedHovertext(self: ArrowItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "arrowitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let aux = cast[int16](uint16(inst.getAuxValue() and 0xffff))
  if aux != 0:
    Potion.getPotion(int32(aux) - 1)[].appendFormattedPotionText(text, PotionPotionType(0), 0.125'f32)

proc buildEffectDescriptionName(self: ArrowItem, inst: ItemInstance): string {.impl: "arrowitem_buildEffectDescriptionName".} =
  let aux = cast[int16](uint16(inst.getAuxValue() and 0xffff))
  if aux == 0:
    return ""
  let id = int32(cast[int16](uint16((int32(aux) - 1) and 0xffff)))
  result = Potion.getPotion(id)[].getPotentencyDescription(PotionPotionType(0), 0.125'f32)
  if result != Util.EMPTY_STRING:
    result = formatGray & result & formatReset

proc isValidAuxValue(self: ArrowItem, aux: int32): bool {.impl: "arrowitem_isValidAuxValue".} =
  if aux == 0:
    return true
  if aux < 6:
    return false
  aux < Potion.getPotionCount()

proc getIcon(self: ArrowItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "arrowitem_getIcon".} =
  if aux == 0:
    return Item_getIcon(self, 0, frame, inventory)
  let potion = Potion.getPotion(aux - 1)
  addr self.tippedIcons[potion[].getMobEffectId()]

proc getMobEffect(self: ArrowItem, potionId: int32): MobEffectInstance {.impl: "arrowitem_getMobEffect".} =
  let potion = Potion.getPotion(potionId)
  result = potion[].getMobEffect()[]
  let duration = result.getDuration()
  var scaled = 1'i32
  if 0xe'u32 < cast[uint32](duration +% 7):
    scaled = duration div 8
  result.setDuration(scaled)

proc destruct(self: ArrowItem) {.impl: "arrowitem_destruct".} = Item_destruct(self)
