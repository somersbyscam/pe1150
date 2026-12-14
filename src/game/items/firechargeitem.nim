import api

proc construct(self: FireChargeItem, name: string, id: int32) {.impl: "firechargeitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))

proc dispense(self: FireChargeItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "firechargeitem_dispense".} =
  let dir = cast[uint8](face)
  let g = Item.mRandom.nextGaussianVec3()
  var dx = 0.0'f32
  if dir == 5:
    dx = 1.0'f32
  if dir == 4:
    dx = -1.0'f32
  var dy = 0.0'f32
  if dir == 1:
    dy = 1.0'f32
  if dir == 0:
    dy = -1.0'f32
  var dz = 0.0'f32
  if dir == 3:
    dz = 1.0'f32
  if dir == 2:
    dz = -1.0'f32
  let aim = Vec3(x: g.x * 0.05000000074505806'f32 + dx, y: g.y * 0.05000000074505806'f32 + dy,
    z: g.z * 0.05000000074505806'f32 + dz)
  let spawner = region.getLevel2().getSpawner()
  let fireball = spawner[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x40005e)), nil, pos, aim)
  if not fireball.isNil:
    container.removeItem(slot, 1)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3f0), pos, 0x13332, nil)
  not fireball.isNil

proc useOn(self: FireChargeItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "firechargeitem_useOn".} =
  let region = entity.getRegion()
  if region.getBlockID(pos).value == 0:
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3f0), initVec3(pos), 0x13332, nil)
    if not entity.getLevel().isClientSide():
      var portal = false
      if region.getBlockID(pos.x, pos.y - 1, pos.z).value == Block.mObsidian.blockId.value:
        let dim = region.getDimension2()
        if int32(dim.getId()) == 0 or int32(dim.getId()) == 1:
          if PortalBlock(Block.mPortal).trySpawnPortal(region, pos):
            portal = true
            if entity.hasCategory(EntityCategory(1)):
              Player(entity).sendEventPacket(newEventPacket(Player(entity), entity.getDimensionId()))
      if not portal:
        discard region.setBlockAndData(pos, FullBlock(id: Block.mFire.blockId, data: 0), 3, entity)
  entity.useItem(inst)
  true

proc calculatePlacePos(self: FireChargeItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "firechargeitem_calculatePlacePos".} =
  case face
  of 0: pos.y = pos.y - 1
  of 1: pos.y = pos.y + 1
  of 2: pos.z = pos.z - 1
  of 3: pos.z = pos.z + 1
  of 4: pos.x = pos.x - 1
  else: pos.x = pos.x + 1
  true

proc destruct(self: FireChargeItem) {.impl: "firechargeitem_destruct".} = Item_destruct(self)
