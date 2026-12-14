import api
import game/blocks/blockstypes

proc isButtonPressed(self: ButtonBlock, aux: int32): bool {.impl: "buttonblock_isButtonPressed".} =
  stateBool(self, 5, uint8(aux and 0xff))

proc construct(self: ButtonBlock, name: string, id: int32, sensitive: bool) {.impl: "buttonblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.sensitive = sensitive
  Block_setTicking(self, false)
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)

proc onPlace(self: ButtonBlock, region: BlockSource, pos: BlockPos) {.impl: "buttonblock_onPlace".} =
  self.onLoaded(region, pos)

proc onRedstoneUpdate(self: ButtonBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "buttonblock_onRedstoneUpdate".} =
  discard

proc onLoaded(self: ButtonBlock, region: BlockSource, pos: BlockPos) {.impl: "buttonblock_onLoaded".} =
  let face = stateValue(self, 0xf, region.getData(pos))
  if region.getLevel2().isClientSide():
    return
  let system = region.getDimension2().getCircuitSystem()
  let c = createCircuit(system, pos, region, Facing.OPPOSITE_FACING[face], ProducerComponent, newProducerComponent(), 0x43535043'u64)
  if c != nil:
    c.setStrength(Redstone.SIGNAL_NONE)
    c.allowAttachments(true)
    c.unk29 = true

proc getVariant(self: ButtonBlock, aux: int32): int32 {.impl: "buttonblock_getVariant".} =
  0

proc getCollisionShape(self: ButtonBlock, outAABB: var AABB, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "buttonblock_getCollisionShape".} =
  if entity != nil and int32(entity.getEntityTypeId()) != 0x400050:
    return false
  self.getShape(outAABB, region.getData(pos), true)
  outAABB.move(initVec3(pos))
  true

proc getShape(self: ButtonBlock, outAABB: var AABB, aux: uint8, pressed: bool) {.impl: "buttonblock_getShape".} =
  let face = stateValue(self, 0xf, aux)
  var d = 0.125'f32
  if stateBool(self, 5, aux) and not pressed:
    d = 0.0625'f32
  case face
  of 0: outAABB.set(0.3125'f32, 1.0'f32 - d, 0.375'f32, 0.6875'f32, 1.0'f32, 0.625'f32)
  of 1: outAABB.set(0.3125'f32, 0.0'f32, 0.375'f32, 0.6875'f32, d, 0.625'f32)
  of 2: outAABB.set(0.3125'f32, 0.375'f32, 1.0'f32 - d, 0.6875'f32, 0.625'f32, 1.0'f32)
  of 3: outAABB.set(0.3125'f32, 0.375'f32, 0.0'f32, 0.6875'f32, 0.625'f32, d)
  of 4: outAABB.set(1.0'f32 - d, 0.375'f32, 0.3125'f32, 1.0'f32, 0.625'f32, 0.6875'f32)
  of 5: outAABB.set(0.0'f32, 0.375'f32, 0.3125'f32, d, 0.625'f32, 0.6875'f32)
  else: discard

proc getVisualShape(self: ButtonBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "buttonblock_getVisualShape".} =
  self.getShape(bufferAABB, aux, false)
  bufferAABB

proc getTickDelay(self: ButtonBlock): int32 {.impl: "buttonblock_getTickDelay".} =
  if self.sensitive: 30 else: 20

proc mayPlace(self: ButtonBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "buttonblock_mayPlace".} =
  let o = Facing.OPPOSITE_FACING[face and 7]
  region.canProvideSupport(pos.neighbor(o), Facing.OPPOSITE_FACING[o and 7], BlockSupportType(0))

proc canAttachTo(T: typedesc[ButtonBlock], region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "buttonblock_canAttachTo".} =
  region.canProvideSupport(pos.neighbor(face), Facing.OPPOSITE_FACING[face and 7], BlockSupportType(0))

proc mayPlace(self: ButtonBlock, region: BlockSource, pos: BlockPos): bool {.impl: "buttonblock_mayPlaceV2".} =
  for i in 0'i8 .. 5'i8:
    if region.canProvideSupport(pos.neighbor(i), Facing.OPPOSITE_FACING[i], BlockSupportType(0)):
      return true
  false

proc isAttachedTo(self: ButtonBlock, region: BlockSource, pos: BlockPos, outAttachedTo: var BlockPos): bool {.impl: "buttonblock_isAttachedTo".} =
  let d = facingOffset(int32(stateValue(self, 0xf, region.getData(pos))))
  outAttachedTo = BlockPos(x: pos.x -% d.x, y: pos.y -% d.y, z: pos.z -% d.z)
  true

proc getPlacementDataValue(self: ButtonBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "buttonblock_getPlacementDataValue".} =
  int32(face) + int32(stateValue(self, 5, entity.getRegion().getData(pos)))

proc neighborChanged(self: ButtonBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "buttonblock_neighborChanged".} =
  let data = region.getData(pos)
  if not self.mayPlace(region, pos, cast[int8](stateValue(self, 0xf, data))):
    self.spawnResources(region, pos, int32(data), 1.0'f32, 0)
    discard region.removeBlock(pos)

proc checkCanSurvive(self: ButtonBlock, region: BlockSource, pos: BlockPos): bool {.impl: "buttonblock_checkCanSurvive".} =
  let data = region.getData(pos)
  result = self.mayPlace(region, pos, cast[int8](stateValue(self, 0xf, data)))
  if not result:
    self.spawnResources(region, pos, int32(data), 1.0'f32, 0)
    discard region.removeBlock(pos)

proc use(self: ButtonBlock, player: Player, pos: BlockPos): bool {.impl: "buttonblock_use".} =
  let region = player.getRegion()
  let full = region.getBlockAndData(pos)
  if not stateBool(self, 5, full.data):
    self.buttonPressed(region, full, initVec3(pos), player)
    region.getTickQueue(pos)[].add(region, pos, self.blockId, (if self.sensitive: 30'i32 else: 20'i32), 0'i32)
  true

proc buttonPressed(self: ButtonBlock, region: BlockSource, fullBlock: FullBlock, pos: Vec3, entity: Entity) {.impl: "buttonblock_buttonPressed".} =
  let st = self.getBlockState(BlockStateBlockStates(5))
  var full = fullBlock
  full.data = uint8(not st.getMask() and uint32(full.data) and 0xff) or blockStateShift(st, 1)
  discard region.setBlockAndData(initBlockPos(pos), full, 3, entity)
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0xdac), Vec3(x: pos.x + 0.5'f32, y: pos.y + 0.5'f32, z: 0.5'f32 + pos.z), 600, nil)
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].setStrength(initBlockPos(pos), Redstone.SIGNAL_MAX)

proc tick(self: ButtonBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "buttonblock_tick".} =
  if region.getLevel2().isClientSide():
    return
  let full = region.getBlockAndData(pos)
  if stateBool(self, 5, full.data):
    if not self.sensitive:
      self.buttonUnpressed(region, full, initVec3(pos))
    else:
      self.checkPressed(region, pos)

proc checkPressed(self: ButtonBlock, region: BlockSource, pos: BlockPos) {.impl: "buttonblock_checkPressed".} =
  let full = region.getBlockAndData(pos)
  let pressed = stateBool(self, 5, full.data)
  var box = initAABB()
  self.getShape(box, full.data, true)
  box.move(initVec3(pos))
  let count = region.getEntities(EntityType(0x400050), box, nil)[].len
  if count == 0:
    if pressed:
      self.buttonUnpressed(region, full, initVec3(pos))
  else:
    if not pressed:
      self.buttonPressed(region, full, initVec3(pos), nil)
    region.getTickQueue(pos)[].add(region, pos, self.blockId, (if self.sensitive: 30'i32 else: 20'i32), 0'i32)

proc buttonUnpressed(self: ButtonBlock, region: BlockSource, fullBlock: FullBlock, pos: Vec3) {.impl: "buttonblock_buttonUnpressed".} =
  let st = self.getBlockState(BlockStateBlockStates(5))
  var full = fullBlock
  full.data = uint8(not st.getMask() and uint32(full.data) and 0xff)
  discard region.setBlockAndData(initBlockPos(pos), full, 3, nil)
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0xdac), Vec3(x: pos.x + 0.5'f32, y: pos.y + 0.5'f32, z: 0.5'f32 + pos.z), 500, nil)
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].setStrength(initBlockPos(pos), Redstone.SIGNAL_NONE)

proc entityInside(self: ButtonBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "buttonblock_entityInside".} =
  if not region.getLevel2().isClientSide() and self.sensitive:
    if not stateBool(self, 5, region.getData(pos)):
      self.checkPressed(region, pos)

proc asItemInstance(self: ButtonBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "buttonblock_asItemInstance".} =
  initItemInstance(Block.mBlocks[self.blockId.value], 1'i32, 5'i32)

proc getResourceCount(self: ButtonBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "buttonblock_getResourceCount".} =
  1

proc getResource(self: ButtonBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "buttonblock_getResource".} =
  int32(self.blockId.value)

proc getSpawnResourcesAuxValue(self: ButtonBlock, aux: uint8): uint8 {.impl: "buttonblock_getSpawnResourcesAuxValue".} =
  5

proc shouldConnectToRedstone(self: ButtonBlock, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "buttonblock_shouldConnectToRedstone".} =
  true

proc isInteractiveBlock(self: ButtonBlock): bool {.impl: "buttonblock_isInteractiveBlock".} =
  true

proc destruct(self: ButtonBlock) {.impl: "buttonblock_destruct".} =
  Block_destruct(self)
