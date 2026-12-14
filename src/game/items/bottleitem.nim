import api

proc construct(self: BottleItem, name: string, id: int32) {.impl: "bottleitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setMaxStackSize(self, 64)
  self.unk2b = true

proc useOn(self: BottleItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "bottleitem_useOn".} =
  let region = entity.getRegion()
  let box = entity.aabb.grow(Vec3(x: 2.0'f32, y: 0.0'f32, z: 2.0'f32))
  let clouds = region.getEntities(EntityType(0x5f), box, entity)
  let id = region.getBlockID(pos)
  var filled = false
  if clouds[].len != 0:
    let cloud = AreaEffectCloud(clouds[][0].get)
    if cloud.getParticle() == 0x29:
      cloud.setRadius(cloud.getRadius() + -0.5'f32)
      self.createBottledItem(entity, inst, Item.mDragon_breath)
      filled = true
  if not filled:
    if entity.isCreative():
      return true
    if id.value != Block.mStillWater.blockId.value:
      return true
    self.createBottledItem(entity, inst, Item.mPotion)
  if entity.hasType(EntityType(0x13f)):
    MinecraftEventing.fireEventItemUsed(Player(entity), inst, MinecraftEventingUseMethod(7))
  true

proc createBottledItem(self: BottleItem, entity: Entity, inst: var ItemInstance, item: Item) {.impl: "bottleitem_createBottledItem".} =
  entity.useItem(inst)
  var bottled = initItemInstance(item)
  if inst.count == 0:
    discard inst.assign(bottled)
  elif not entity.add(bottled):
    entity.drop(bottled, false)
  if entity.hasType(EntityType(0x13f)):
    MinecraftEventing.fireEventItemAcquired(Player(entity), bottled, uint32(bottled.count), MinecraftEventingAcquisitionMethod(9))

proc isLiquidClipItem(self: BottleItem, aux: int32): bool {.impl: "bottleitem_isLiquidClipItem".} = true

proc destruct(self: BottleItem) {.impl: "bottleitem_destruct".} = Item_destruct(self)
