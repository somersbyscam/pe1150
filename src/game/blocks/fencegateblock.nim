import api
import game/blocks/blockstypes
import game/blocks/blockstypes

proc construct(self: FenceGateBlock, name: string, id: int32, woodType: WoodBlockType) {.impl: "fencegateblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))
  self.setSolid(false)
  self.properties = BlockProperty(0x10)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc onLoaded(self: FenceGateBlock, region: BlockSource, pos: BlockPos) {.impl: "fencegateblock_onLoaded".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if c != nil:
      let full = region.getBlockAndData(pos)
      c.setStrength(if stateBool(self, 0x1a, full.data): Redstone.SIGNAL_MAX else: Redstone.SIGNAL_MIN)
      c.unk29 = true

proc onPlace(self: FenceGateBlock, region: BlockSource, pos: BlockPos) {.impl: "fencegateblock_onPlace".} =
  self.checkIsInWall(region, pos)
  self.onLoaded(region, pos)

proc checkIsInWall(self: FenceGateBlock, region: BlockSource, pos: BlockPos) {.impl: "fencegateblock_checkIsInWall".} =
  let cur = region.getBlockAndData(pos)
  var a = 0'u8
  var b = 0'u8
  case blockStateValue(self.getBlockState(BlockStateBlockStates(0xc)), cur.data)
  of 0, 2:
    a = region.getBlockID(pos.x + 1, pos.y, pos.z).value
    b = region.getBlockID(pos.x - 1, pos.y, pos.z).value
  of 1, 3:
    a = region.getBlockID(pos.x, pos.y, pos.z + 1).value
    b = region.getBlockID(pos.x, pos.y, pos.z - 1).value
  else:
    discard
  let wall = Block.mCobblestoneWall.blockId.value
  let st = self.getBlockState(BlockStateBlockStates(0x14))
  let data = blockStateInsert(st, cur.data, uint32(a == wall or b == wall))
  if data != cur.data:
    discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: data), 3, nil)
    pushEntitiesOutOf(self, region, pos)

proc onRedstoneUpdate(self: FenceGateBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "fencegateblock_onRedstoneUpdate".} =
  if not isFirstTime:
    let cur = region.getBlockAndData(pos)
    let st = self.getBlockState(BlockStateBlockStates(0x1a))
    let open = st.getBool(cur.data)
    discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: blockStateInsert(st, cur.data, uint32(0 < strength))), 2, nil)
    pushEntitiesOutOf(self, region, pos)
    if (0 < strength) xor open:
      region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x3eb),
        Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), 0, nil)

proc onOpenChanged(self: FenceGateBlock, region: BlockSource, pos: BlockPos) {.impl: "fencegateblock_onOpenChanged".} =
  pushEntitiesOutOf(self, region, pos)

proc mayPlace(self: FenceGateBlock, region: BlockSource, pos: BlockPos): bool {.impl: "fencegateblock_mayPlace".} =
  if not region.getMaterial(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).isSolid():
    return false
  Block_mayPlace(self, region, pos)

proc getAABB(self: FenceGateBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "fencegateblock_getAABB".} =
  let v = initVec3(pos)
  if not isClipping:
    let data = region.getData(pos)
    if self.getBlockState(BlockStateBlockStates(0x1a)).getBool(data):
      return AABB.EMPTY
    if (blockStateValue(self.getBlockState(BlockStateBlockStates(0xc)), data) or 2) == 2:
      bufferAABB.set(Vec3(x: v.x, y: v.y, z: 0.375'f32 + v.z), Vec3(x: v.x + 1'f32, y: v.y + 1.5'f32, z: v.z + 0.625'f32))
    else:
      bufferAABB.set(Vec3(x: 0.375'f32 + v.x, y: v.y, z: v.z), Vec3(x: v.x + 0.625'f32, y: v.y + 1.5'f32, z: v.z + 1'f32))
    return bufferAABB
  bufferAABB.set(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  bufferAABB.move(v)
  bufferAABB

proc isOpen(self: FenceGateBlock, aux: int32): bool {.impl: "fencegateblock_isOpen".} =
  self.getBlockState(BlockStateBlockStates(0x1a)).getBool(uint8(aux and 0xff))

proc neighborChanged(self: FenceGateBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "fencegateblock_neighborChanged".} =
  self.checkIsInWall(region, pos)

proc getPlacementDataValue(self: FenceGateBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "fencegateblock_getPlacementDataValue".} =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  discard st.getMask()
  int32((uint32((i -% int32(f < float32(i))) and 3) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)

proc use(self: FenceGateBlock, player: Player, pos: BlockPos): bool {.impl: "fencegateblock_use".} =
  let region = player.getRegion()
  let cur = region.getBlockAndData(pos)
  let openState = self.getBlockState(BlockStateBlockStates(0x1a))
  var data = cur.data
  if not openState.getBool(data):
    let f = player.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
    let i = ftoi(f)
    let dir = i -% int32(f < float32(i))
    let facing = self.getBlockState(BlockStateBlockStates(0xc))
    if blockStateValue(facing, data) == uint32((dir +% 2) and 3):
      data = blockStateInsert(facing, data, uint32(dir and 3))
    data = blockStateInsert(openState, data, 1)
  else:
    data = blockStateInsert(openState, data, 0)
  discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: data), 3, player)
  pushEntitiesOutOf(self, region, pos)
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x3eb),
    Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), 0, nil)
  true

proc isInWall(self: FenceGateBlock, aux: int32): bool {.impl: "fencegateblock_isInWall".} =
  self.getBlockState(BlockStateBlockStates(0x14)).getBool(uint8(aux and 0xff))

proc isInteractiveBlock(self: FenceGateBlock): bool {.impl: "fencegateblock_isInteractiveBlock".} =
  true

proc destruct(self: FenceGateBlock) {.impl: "fencegateblock_destruct".} =
  Block_destruct(self)
