import api

proc construct(self: BlockPlanterItem, name: string, id: int32, blk: Block, useBlockDescription: bool) {.impl: "blockplanteritem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.plantBlockId = blk.blockId
  self.unk71 = 0
  if useBlockDescription:
    self.descriptionId = blk.getDescriptionId()

proc useOn(self: BlockPlanterItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "blockplanteritem_useOn".} =
  let region = entity.getRegion()
  if inst.count == 0:
    return false
  let blk = Block.mBlocks[self.plantBlockId.value]
  if blk == nil:
    return true
  var buf = initAABB()
  let box = blk.getAABB(region, pos, buf, 0, false, 0)
  if not (box.isEmpty() or region.isUnobstructedByEntities(box, nil)):
    return false
  if not region.mayPlace(self.plantBlockId, pos, face, entity, false, nil):
    return false
  let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  let data = uint8(blk.getPlacementDataValue(entity, pos, face, Vec3(x: clickX, y: clickY, z: clickZ), aux) and 0xff)
  if region.setBlockAndData(pos, FullBlock(id: self.plantBlockId, data: data), 3, entity):
    var placed = pos
    discard self.updateCustomBlockEntityTag(region, inst, placed)
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
    let soundPos = initVec3(BlockPos(x: half.x + pos.x, y: half.y + pos.y, z: half.z + pos.z))
    region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(5), soundPos, int32(self.plantBlockId.value), EntityType(1), false, false)
    if entity.hasCategory(EntityCategory(1)):
      MinecraftEventing.fireEventItemUsed(Player(entity), inst, MinecraftEventingUseMethod(6))
      MinecraftEventing.fireEventBlockPlaced(Player(entity), FullBlock(id: self.plantBlockId, data: data))
    entity.useItem(inst)
    let be = region.getBlockEntity(pos)
    if be != nil and inst.hasCustomHoverName():
      be.setCustomName(inst.getCustomName())
  true

proc calculatePlacePos(self: BlockPlanterItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "blockplanteritem_calculatePlacePos".} =
  let region = entity.getRegion()
  let blk = region.getBlock(pos)
  if not blk.isType(Block.mAir) and blk.canBeBuiltOver(region, pos):
    face = 1
    return true
  pos = pos.neighbor(face)
  true

proc isEmissive(self: BlockPlanterItem, aux: int32): bool {.impl: "blockplanteritem_isEmissive".} =
  Block.mLightEmission[self.plantBlockId.value].value != 0

proc destruct(self: BlockPlanterItem) {.impl: "blockplanteritem_destruct".} = Item_destruct(self)
