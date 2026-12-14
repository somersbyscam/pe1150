import api

proc construct(self: BottleItem, name: string, id: int32) {.impl: "bottleitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setMaxStackSize(self, 64)
  self.unk2b = true

proc collectBreath(self: BottleItem, inst: var ItemInstance, entity: Entity): bool =
  let box = entity.aabb.grow(Vec3(x: 2.0'f32, y: 0.0'f32, z: 2.0'f32))
  var nearest: AreaEffectCloud
  var distance = high(float32)
  for candidate in entity.getDimension().getEntityIdMap()[].values:
    let e = candidate.get
    if e == nil or e.getEntityTypeId() != 0x5f or e.isRemoved():
      continue
    let cloud = AreaEffectCloud(e)
    if cloud.getParticle() != 0x29 or cloud.getRadius() < 0.5'f32:
      continue
    let p = cloud.getPos()
    let r = cloud.getRadius()
    if p.y > box.max.y or p.y + 1 < box.min.y or
        p.x + r < box.min.x or p.x - r > box.max.x or
        p.z + r < box.min.z or p.z - r > box.max.z:
      continue
    let d = entity.distanceToSqr(p)
    if d < distance:
      nearest = cloud
      distance = d
  if nearest == nil:
    return false
  nearest.setRadius(nearest.getRadius() - 0.5'f32)
  self.createBottledItem(entity, inst, Item.mDragon_breath)
  true

proc use(self: BottleItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "bottleitem_use".} =
  if not self.collectBreath(inst, player):
    return Item_use(self, inst, player)
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(7))
  addr inst

proc useOn(self: BottleItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "bottleitem_useOn".} =
  if not self.collectBreath(inst, entity):
    if entity.isCreative():
      return true
    if entity.getRegion().getBlockID(pos).value != Block.mStillWater.blockId.value:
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
