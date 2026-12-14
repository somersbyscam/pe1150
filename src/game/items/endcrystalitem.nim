import api

proc construct(self: EndCrystalItem, name: string, id: int32) {.impl: "endcrystalitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.unk2b = true

proc useOn(self: EndCrystalItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "endcrystalitem_useOn".} =
  let region = entity.getRegion()
  let id = region.getBlockID(pos)
  if id.value != Block.mObsidian.blockId.value and id.value != Block.mBedrock.blockId.value:
    return false
  let above = region.getBlockID(pos.x, pos.y + 1, pos.z)
  let above2 = region.getBlockID(pos.x, pos.y + 2, pos.z)
  if above.value != Block.mAir.blockId.value or above2.value != above.value:
    return false
  let v = initVec3(pos)
  let box = initAABB(v, Vec3(x: v.x + 1.0'f32, y: v.y + 2.0'f32, z: 1.0'f32 + v.z))
  if region.getEntities(nil, box)[].len != 0:
    return false
  let level = entity.getLevel()
  if not level.isClientSide():
    let ident = initEntityDefinitionIdentifier(EntityType(0x47))
    let at = Vec3(x: v.x + 0.5'f32, y: v.y + 1.5'f32, z: 0.5'f32 + v.z)

    discard level.addEntity(region, EntityFactory.createSpawnedEntity(ident, entity, at, Vec2.ZERO))
  if int32(entity.getDimensionId()) == 2:
    TheEndDimension(entity.getDimension()).dragonFight[].tryRespawn()
  if not entity.isCreative():
    inst.remove(1)
  true

proc destruct(self: EndCrystalItem) {.impl: "endcrystalitem_destruct".} = Item_destruct(self)
