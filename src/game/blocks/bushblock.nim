import api

proc construct(self: BushBlock, name: string, id: int32, material: Material) {.impl: "bushblock_construct".} =
  construct(Block(self), name, id, material)
  Block_setTicking(self, true)
  self.setVisualShape(Vec3(x: 0.30000001192092896'f32, y: 0'f32, z: 0.30000001192092896'f32), Vec3(x: 0.699999988079071'f32, y: 0.6000000238418579'f32, z: 0.699999988079071'f32))
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(6)
  self.properties = BlockProperty(0x2000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc neighborChanged(self: BushBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "bushblock_neighborChanged".} =
  self.checkAlive(region, pos)

proc tick(self: BushBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "bushblock_tick".} =
  self.checkAlive(region, pos)

proc canSurvive(self: BushBlock, region: BlockSource, pos: BlockPos): bool {.impl: "bushblock_canSurvive".} =
  self.mayPlaceOn(region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)))

proc getAABB(self: BushBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "bushblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let shape = self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.set(shape.min, shape.max)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc growCrops(self: BushBlock, region: BlockSource, pos: BlockPos) {.impl: "bushblock_growCrops".} =
  let st = self.getBlockState(BlockStateBlockStates(0x11))
  let data = region.getData(pos)
  let age = (uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  let n = age + 2 + region.getLevel2().getRandom().genrand_int32() mod 3
  discard region.setBlockAndData(pos.x, pos.y, pos.z, self.blockId, uint8((if n < 8: n else: 7'u32) and 0xff), 3)

proc onPlace(self: BushBlock, region: BlockSource, pos: BlockPos) {.impl: "bushblock_onPlace".} =
  self.checkAlive(region, pos)
  Block_onPlace(self, region, pos)

proc mayPlaceOn(self: BushBlock, other: Block): bool {.impl: "bushblock_mayPlaceOn".} =
  other.isType(Block.mGrass) or other.isType(Block.mDirt) or other.isType(Block.mFarmland) or other.isType(Block.mPodzol)

proc checkAlive(self: BushBlock, region: BlockSource, pos: BlockPos) {.impl: "bushblock_checkAlive".} =
  if not self.canSurvive(region, pos):
    let id = self.blockId.value
    if id == Block.mTallgrass.blockId.value or id == Block.mDoublePlant.blockId.value or id == Block.mDeadBush.blockId.value:
      region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32(id), nil)
    self.spawnResources(region, pos, int32(region.getData(pos)), 1'f32, 0)
    discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)

proc destruct(self: BushBlock) {.impl: "bushblock_destruct".} =
  Block_destruct(self)
