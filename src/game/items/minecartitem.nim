import api

proc construct(self: MinecartItem, name: string, id: int32, minecartType: MinecartType) {.impl: "minecartitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.minecartType = minecartType
  discard Item_setMaxStackSize(self, 1)
  self.unk2b = true

proc addMinecart(kind: MinecartType, summoner: Entity, region: BlockSource, pos: Vec3, name: string) =
  var ident = initEntityDefinitionIdentifier()
  case int32(kind)
  of 0:
    ident = initEntityDefinitionIdentifier(EntityType(0x80054))
  of 1:
    ident = initEntityDefinitionIdentifier(EntityType(0x80062))
  of 2:
    ident = initEntityDefinitionIdentifier(EntityType(0x80000))
  of 3:
    ident = initEntityDefinitionIdentifier(EntityType(0x80061))
  of 4:
    ident = initEntityDefinitionIdentifier(EntityType(0x80000))
  of 5:
    ident = initEntityDefinitionIdentifier(EntityType(0x80060))
  of 6:
    ident = initEntityDefinitionIdentifier(EntityType(0x80064))
  else:
    return
  let cart = EntityFactory.createSpawnedEntity(ident, summoner, pos, Vec2.ZERO)
  if not cart.isNil:
    if name.len != 0:
      cart.setNameTag(name)
    discard region.getLevel().addEntity(region, cart)

proc useOn(self: MinecartItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "minecartitem_useOn".} =
  let id = entity.getRegion().getBlockID(pos)
  let level = entity.getLevel()
  if not BaseRailBlock.isRail(int32(id.value)):
    return false
  let box = initAABB(initVec3(pos), initVec3(BlockPos(x: pos.x + 1, y: pos.y + 1, z: pos.z + 1)))
  let found = entity.getRegion().getEntities(nil, box)
  if found[].len == 0:
    if not level.isClientSide():
      let kind = self.minecartType
      let region = entity.getRegion()
      let at = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
      addMinecart(kind, entity, region, at, inst.getCustomName())
    entity.useItem(inst)
  true

proc dispense(self: MinecartItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "minecartitem_dispense".} =
  let target = initBlockPos(pos)
  let blk = region.getBlock(target)
  let below = region.getBlock(BlockPos(x: target.x, y: target.y - 1, z: target.z))
  var base = target
  if not blk.isRailBlock():
    if not blk.isType(Block.mAir):
      return false
    if not below.isRailBlock():
      return false
    base = BlockPos(x: target.x, y: target.y - 1, z: target.z)
  let v = initVec3(base)
  let dir = cast[uint8](face)
  var x = v.x + 0.5'f32
  let y = v.y + 0.5'f32
  var z = 0.5'f32 + v.z
  var east = 1.0'f32
  if dir != 5:
    east = 0.0'f32
  var dx = -0.125'f32
  if dir != 4:
    dx = east * 0.125'f32
  x = x + dx
  var south = 1.0'f32
  if dir != 3:
    south = 0.0'f32
  var dz = -0.125'f32
  if dir != 2:
    dz = south * 0.125'f32
  z = z + dz
  addMinecart(self.minecartType, nil, region, Vec3(x: x, y: y, z: z), container.getItem(slot).getCustomName())
  region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e8), pos, 0x3e8, nil)
  container.removeItem(slot, 1)
  true

proc isDestructive(self: MinecartItem, aux: int32): bool {.impl: "minecartitem_isDestructive".} = int32(self.minecartType) == 3

proc destruct(self: MinecartItem) {.impl: "minecartitem_destruct".} = Item_destruct(self)
