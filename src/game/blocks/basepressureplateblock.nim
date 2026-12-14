import api
import game/blocks/blockstypes

proc destruct(self: BasePressurePlateBlock) {.impl: "basepressureplateblock_destruct".} =
  Block_destruct(self)

proc construct(self: BasePressurePlateBlock, name: string, id: int32, material: Material) {.impl: "basepressureplateblock_construct".} =
  construct(Block(self), name, id, material)
  self.unk27c = ""
  Block_setTicking(self, false)
  self.setSolid(false)
  self.properties = BlockProperty(0x2020000)
  Block.mTranslucency[id] = 0.2'f32

proc getVisualShape(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "basepressureplateblock_getVisualShape".} =
  self.getVisualShape(region.getData(pos), bufferAABB, isClipping)

proc getVisualShape(self: BasePressurePlateBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "basepressureplateblock_getVisualShapeV2".} =
  let h = if Redstone.SIGNAL_NONE < int32(stateValue(self, 0x21, aux)): 0.03125'f32 else: 0.0625'f32
  bufferAABB.set(Vec3(x: 0.0625'f32, y: 0'f32, z: 0.0625'f32), Vec3(x: 0.9375'f32, y: h, z: 0.9375'f32))
  bufferAABB

proc getRedstoneSignal(self: BasePressurePlateBlock, aux: uint8): int32 {.impl: "basepressureplateblock_getRedstoneSignal".} =
  int32(stateValue(self, 0x21, aux))

proc getTickDelay(self: BasePressurePlateBlock): int32 {.impl: "basepressureplateblock_getTickDelay".} =
  20

proc getCollisionShape(self: BasePressurePlateBlock, outAABB: var AABB, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "basepressureplateblock_getCollisionShape".} =
  let shape = self.getVisualShape(region, pos, outAABB, false)
  outAABB = shape
  true

proc getAABB(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "basepressureplateblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  discard self.getCollisionShape(bufferAABB, region, pos, nil)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc checkIsPathable(self: BasePressurePlateBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "basepressureplateblock_checkIsPathable".} =
  true

proc mayPlace(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos): bool {.impl: "basepressureplateblock_mayPlace".} =
  region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(2))

proc isAttachedTo(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, outAttachedTo: var BlockPos): bool {.impl: "basepressureplateblock_isAttachedTo".} =
  outAttachedTo = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  true

proc tick(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "basepressureplateblock_tick".} =
  if region.getLevel2().isClientSide():
    return
  let old = self.getSignalForData(int32(stateValue(self, 0x21, region.getData(pos))))
  let new = self.getSignalStrength(region, pos)
  self.checkPressed(region, pos, old, new)

proc checkPressed(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, oldSignal: int32, newSignal: int32) {.impl: "basepressureplateblock_checkPressed".} =
  let none = Redstone.SIGNAL_NONE
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].setStrength(pos, newSignal)
  let st = self.getBlockState(BlockStateBlockStates(0x21))
  let data = blockStateShift(st, cast[uint32](self.getDataForSignal(newSignal)))
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: data), 3, nil)
  if (none < newSignal) != (none < oldSignal):
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0xdac), initVec3(pos), (if none < newSignal: 600'i32 else: 500'i32), nil)
  if none < newSignal:
    let queue = region.getTickQueue(pos)
    queue[].add(region, pos, self.blockId, self.getTickDelay(), 0'i32)

proc entityInside(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "basepressureplateblock_entityInside".} =
  if region.getLevel2().isClientSide():
    return
  if int32(entity.getEntityTypeId()) == 0x45:
    return
  let old = self.getSignalForData(int32(stateValue(self, 0x21, region.getData(pos))))
  let new = self.getSignalStrength(region, pos)
  if old == Redstone.SIGNAL_NONE and Redstone.SIGNAL_NONE < new:
    region.getTickQueue(pos)[].remove(pos, self.blockId)
    self.checkPressed(region, pos, old, new)

proc getSensitiveAABB(self: BasePressurePlateBlock, pos: BlockPos): AABB {.impl: "basepressureplateblock_getSensitiveAABB".} =
  initAABB(float32(pos.x) + -0.0625'f32, float32(pos.y), -0.0625'f32 + float32(pos.z),
    float32(pos.x) + 1.0625'f32, 0.25'f32 + float32(pos.y), float32(pos.z) + 1.0625'f32)

proc onLoaded(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos) {.impl: "basepressureplateblock_onLoaded".} =
  if region.getLevel2().isClientSide():
    return
  let system = region.getDimension2().getCircuitSystem()
  let c = createCircuit(system, pos, region, 0'i8, ProducerComponent, newProducerComponent(), 0x43535043'u64)
  if c != nil:
    c.setStrength(self.getSignalStrength(region, pos))
    c.allowAttachments(true)

proc onPlace(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos) {.impl: "basepressureplateblock_onPlace".} =
  self.onLoaded(region, pos)

proc neighborChanged(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "basepressureplateblock_neighborChanged".} =
  if region.getLevel2().isClientSide():
    return
  if not self.mayPlace(region, pos):
    self.spawnResources(region, pos, 0, 1.0'f32, 0)
    discard region.setBlock(pos, BlockID.AIR, 3)

proc shouldConnectToRedstone(self: BasePressurePlateBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "basepressureplateblock_shouldConnectToRedstone".} =
  true

proc getVariant(self: BasePressurePlateBlock, aux: int32): int32 {.impl: "basepressureplateblock_getVariant".} =
  0
