import api

proc construct(self: SlabBlock, name: string, id: int32, a2: bool, a3: Material) {.impl: "slabblock_construct".} =
  construct(Block(self), name, id, a3)
  self.fullSize = a2
  self.setSolid(a2)
  self.setPushesOutItems(self.fullSize)
  if not self.fullSize:
    self.properties = BlockProperty(2)

proc getVisualShape(self: SlabBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "slabblock_getVisualShape".} =
  var y0 = 0'f32
  var y1 = 1'f32
  if not self.fullSize:
    if Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(aux):
      y0 = 0.5'f32
    else:
      y1 = 0.5'f32
  bufferAABB.set(0'f32, y0, 0'f32, 1'f32, y1, 1'f32)
  bufferAABB

proc isBottomSlab(T: typedesc[SlabBlock], a0: int32): bool {.impl: "slabblock_isBottomSlab".} =
  not Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(uint8(a0 and 0xff))

proc getPlacementDataValue(self: SlabBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "slabblock_getPlacementDataValue".} =
  if not self.fullSize and (a2 == 0 or (a2 != 1 and not (0.5'f32 >= a3.y))):
    let st = self.getBlockState(BlockStateBlockStates(0x25))
    return int32((not st.getMask() and cast[uint32](a4) or (1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f))) and 0xff)
  a4

proc getResourceCount(self: SlabBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "slabblock_getResourceCount".} =
  if self.fullSize: 2 else: 1

proc isBottomSlab(self: SlabBlock, region: BlockSource, pos: BlockPos): bool {.impl: "slabblock_isBottomSlabV2".} =
  not Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(region.getData(pos))

proc shouldRenderFace(self: SlabBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "slabblock_shouldRenderFace".} =
  if self.fullSize:
    return Block_shouldRenderFace(self, a0, a1, a2, a3)
  if cast[uint8](a2) > 1 and not Block_shouldRenderFace(self, a0, a1, a2, a3):
    return false
  let opp = int(Facing.OPPOSITE_FACING[int(a2)])
  let np = BlockPos(x: Facing.STEP_X[opp] + a1.x, y: Facing.STEP_Y[opp] + a1.y, z: Facing.STEP_Z[opp] + a1.z)
  let top = Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(a0.getData(np))
  if not top:
    if a2 == 1:
      return true
    if a2 == 0 and Block_shouldRenderFace(self, a0, a1, 0, a3):
      return true
  else:
    if a2 == 0:
      return true
    if a2 == 1 and Block_shouldRenderFace(self, a0, a1, 1, a3):
      return true
  let id = a0.getBlockID(a1).value
  if id == Block.mWoodenSlab.blockId.value or id == Block.mStoneSlab.blockId.value or id == Block.mStoneSlab2.blockId.value:
    return not Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(a0.getData(a1))
  true

proc isObstructingChests(self: SlabBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "slabblock_isObstructingChests".} =
  not Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(a0.getData(a1))

proc canBeSilkTouched(self: SlabBlock): bool {.impl: "slabblock_canBeSilkTouched".} =
  false

proc getRedstoneProperty(self: SlabBlock, region: BlockSource, pos: BlockPos): BlockProperty {.impl: "slabblock_getRedstoneProperty".} =
  BlockProperty(int32(uint32(Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(region.getData(pos))) shl 23))

proc checkIsPathable(self: SlabBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "slabblock_checkIsPathable".} =
  let fb = entity.getRegion().getBlockAndData(pathPos)
  let id = fb.id.value
  if id == Block.mWoodenSlab.blockId.value or id == Block.mStoneSlab.blockId.value or id == Block.mStoneSlab2.blockId.value:
    if not Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(fb.data):
      return true
  Block_checkIsPathable(self, entity, lastPathPos, pathPos)

proc getMobToSpawn(self: SlabBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "slabblock_getMobToSpawn".} =
  let fb = region.getBlockAndData(pos)
  let id = fb.id.value
  if id == Block.mWoodenSlab.blockId.value or id == Block.mStoneSlab.blockId.value or id == Block.mStoneSlab2.blockId.value:
    if Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x25)).getBool(fb.data):
      return Block_getMobToSpawn(self, region, pos)
  nil

proc destruct(self: SlabBlock) {.impl: "slabblock_destruct".} =
  Block_destruct(self)
