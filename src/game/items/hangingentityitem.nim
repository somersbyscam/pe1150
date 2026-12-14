import api

proc construct(self: HangingEntityItem, name: string, id: int32, entityType: EntityType) {.impl: "hangingentityitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.entityType = entityType

proc useOn(self: HangingEntityItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "hangingentityitem_useOn".} =
  if cast[uint8](face) < 2:
    return false
  let region = entity.getRegion()
  let level = region.getLevel2()
  if int32(self.entityType) != 0x400053:
    return false
  level.broadcastLevelEvent(LevelEvent(0x410), initVec3(pos), 0, nil)
  let ident = initEntityDefinitionIdentifier(EntityType(0x400053))
  let hanging = EntityFactory.createSpawnedEntity(ident, entity, initVec3(pos), Vec2.ZERO)
  if hanging.isNil:
    return false
  if HangingEntity(hanging).placeHangingEntity(region, int32(cast[uint8](Direction.FACING_DIRECTION[face]))):
    if not level.isClientSide():
      discard level.addEntity(region, hanging)
    entity.useItem(inst)
  true

proc destruct(self: HangingEntityItem) {.impl: "hangingentityitem_destruct".} = Item_destruct(self)
