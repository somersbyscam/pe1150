import game/entity/entitytypes
import api

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if not region.isNil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

proc construct(self: TntBlock, name: string, id: int32) {.impl: "tntblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x11)))

proc getResourceCount(self: TntBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "tntblock_getResourceCount".} =
  1

proc onLoaded(self: TntBlock, a0: BlockSource, a1: BlockPos) {.impl: "tntblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    discard circuitCreate(system, a1, a0, 0, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)

proc onExploded(self: TntBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "tntblock_onExploded".} =
  let level = a0.getLevel2()
  let v = Vec3(x: float32(a1.x) + 0.5'f32, y: float32(a1.y), z: float32(a1.z) + 0.5'f32)
  var id: EntityDefinitionIdentifier
  id.construct("minecraft", GlobalScope.entityTypeToString(EntityType(0x41), EntityTypeNamespaceRules(0)), "from_explosion")
  let e = EntityFactory.createSpawnedEntity(id, a2, v, Vec2.ZERO)
  if not e.isNil:
    discard level.addEntity(a0, e)

proc destroy(self: TntBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: Entity) {.impl: "tntblock_destroy".} =
  let level = a0.getLevel2()
  if not level.isClientSide():
    if self.getBlockState(BlockStateBlockStates(0xe)).getBool(uint8(a2 and 0xff)):
      var id: EntityDefinitionIdentifier
      id.construct(EntityType(0x41))
      let b = initVec3(a1)
      let v = Vec3(x: b.x + 0.5'f32, y: b.y + 0.5'f32, z: 0.5'f32 + b.z)
      let e = EntityFactory.createSpawnedEntity(id, a3, v, Vec2.ZERO)
      if not e.isNil:
        level.broadcastDimensionEvent(a0, LevelEvent(0x3ed), e.getPos(), 0, nil)
        discard level.addEntity(a0, e)

proc shouldExplode(self: TntBlock, a0: uint8): bool {.impl: "tntblock_shouldExplode".} =
  self.getBlockState(BlockStateBlockStates(0xe)).getBool(a0)

proc use(self: TntBlock, player: Player, pos: BlockPos): bool {.impl: "tntblock_use".} =
  var item = initItemInstance(player.getSelectedItem()[])
  var can = false
  if item.valid and not item.item.isNil and not item.isNull():
    can = true
    if item.item != Item.mFlintAndSteel and item.item != Item.mFireCharge:
      can = EnchantUtils.hasEnchant(0xd, item)
  let level = player.getLevel()
  if level.getGameRules().hasRule(GameRules.ALLOW_DESTRUCTIVE_OBJECTS):
    can = can and level.getGameRules().getBool(GameRules.ALLOW_DESTRUCTIVE_OBJECTS)
  if not can:
    return Block_use(self, player, pos)
  let region = player.getRegion()
  let st = self.getBlockState(BlockStateBlockStates(0xe))
  item.hurtAndBreak(1, player)
  player.setSelectedItem(item)
  discard region.setBlockAndData(pos, FullBlock(id: BlockID.AIR, data: 0), 3, player)
  self.destroy(region, pos, int32((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff), player)
  true

proc canProvideSupport(self: TntBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: BlockSupportType): bool {.impl: "tntblock_canProvideSupport".} =
  true

proc dispense(self: TntBlock, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "tntblock_dispense".} =
  let level = region.getLevel2()
  let bp = initBlockPos(pos)
  var id: EntityDefinitionIdentifier
  id.construct(EntityType(0x41))
  let b = initVec3(bp)
  let v = Vec3(x: b.x + 0.5'f32, y: b.y + 0.5'f32, z: 0.5'f32 + b.z)
  let e = EntityFactory.createSpawnedEntity(id, nil, v, Vec2.ZERO)
  if e.isNil:
    return false
  discard level.addEntity(region, e)
  region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
  level.broadcastDimensionEvent(region, LevelEvent(0x3ed), initVec3(bp), 0, nil)
  container.removeItem(slot, 1)
  true

proc onRedstoneUpdate(self: TntBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "tntblock_onRedstoneUpdate".} =
  if 0 < a2:
    let st = self.getBlockState(BlockStateBlockStates(0xe))
    self.destroy(a0, a1, int32((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff), nil)
    discard a0.setBlock(a1.x, a1.y, a1.z, BlockID.AIR, 3)

proc onPlace(self: TntBlock, a0: BlockSource, a1: BlockPos) {.impl: "tntblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc destruct(self: TntBlock) {.impl: "tntblock_destruct".} =
  Block_destruct(self)
