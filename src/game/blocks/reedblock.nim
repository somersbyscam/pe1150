import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: ReedBlock, name: string, id: int32) {.impl: "reedblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setVisualShape(self, Vec3(x: 0.125'f32, y: 0'f32, z: 0.125'f32), Vec3(x: 0.875'f32, y: 1'f32, z: 0.875'f32))
  self.setTicking(true)
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc tick(self: ReedBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "reedblock_tick".} =
  if a0.isEmptyBlock(BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)):
    var height = 0'i32
    var dy = -1'i32
    while true:
      let id = a0.getBlockID(BlockPos(x: a1.x, y: a1.y + dy, z: a1.z))
      inc height
      dec dy
      if id.value != self.blockId.value:
        break
    if height < 3:
      let age = stateGet(self.getBlockState(BlockStateBlockStates(1)), a0.getData(a1))
      if age == 0xf:
        discard a0.setBlock(a1.x, a1.y + 1, a1.z, self.blockId, 3)
        discard a0.setBlockAndData(a1.x, a1.y, a1.z, FullBlock(id: self.blockId, data: 0), 4)
      else:
        let st = self.getBlockState(BlockStateBlockStates(1))
        discard a0.setBlockAndData(a1.x, a1.y, a1.z, self.blockId, uint8(((age + 1) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff), 4)

proc getAge(self: ReedBlock, a0: uint8): uint32 {.impl: "reedblock_getAge".} =
  stateGet(self.getBlockState(BlockStateBlockStates(1)), a0)

proc mayPlace(self: ReedBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "reedblock_mayPlace".} =
  let below = a0.getBlockID(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)).value
  let water = Material.getMaterial(MaterialType(5))
  if below == self.blockId.value:
    return true
  if below != Block.mGrass.blockId.value and below != Block.mDirt.blockId.value and
      below != Block.mSand.blockId.value and below != Block.mPodzol.blockId.value:
    return false
  let frosted = Block.mFrostedIce.blockId.value
  let sides = [BlockPos(x: a1.x - 1, y: a1.y - 1, z: a1.z), BlockPos(x: a1.x + 1, y: a1.y - 1, z: a1.z),
    BlockPos(x: a1.x, y: a1.y - 1, z: a1.z - 1), BlockPos(x: a1.x, y: a1.y - 1, z: a1.z + 1)]
  for i in 0 ..< 4:
    if a0.getMaterial(sides[i]) == water:
      return true
    if a0.getBlockID(sides[i]).value == frosted:
      return true
  false

proc neighborChanged(self: ReedBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "reedblock_neighborChanged".} =
  self.checkAlive(a0, a1)

proc checkAlive(self: ReedBlock, region: BlockSource, pos: BlockPos) {.impl: "reedblock_checkAlive".} =
  if not self.canSurvive(region, pos):
    discard self.popResource(region, pos, initItemInstance(Item.mReeds))
    discard region.setBlock(pos, BlockID.AIR, 3)

proc onFertilized(self: ReedBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "reedblock_onFertilized".} =
  var bottom = pos.y
  while bottom >= 2:
    let below = bottom - 1
    let id = region.getBlockID(pos.x, below, pos.z)
    bottom = below
    if id.value != self.blockId.value:
      bottom = below + 1
      break
  var top = pos.y + 1
  while top < int32(region.maxHeight):
    if region.getBlockID(pos.x, top, pos.z).value != self.blockId.value:
      break
    inc top
  let limit = bottom + 3
  if limit - top < 1:
    return false
  while limit != top:
    if not region.isEmptyBlock(pos.x, top, pos.z):
      break
    discard region.setBlockAndData(pos.x, top, pos.z, FullBlock(id: self.blockId, data: 0), 3)
    inc top
  true

proc getColor(self: ReedBlock, a0: BlockSource, a1: BlockPos): int32 {.impl: "reedblock_getColor".} =
  a0.getGrassColor(a1)

proc canSurvive(self: ReedBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "reedblock_canSurvive".} =
  self.mayPlace(a0, a1)

proc getAABB(self: ReedBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "reedblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  bufferAABB.set(Vec3.ZERO, Vec3.ONE)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getResource(self: ReedBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "reedblock_getResource".} =
  int32(Item.mReeds.id)

proc asItemInstance(self: ReedBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "reedblock_asItemInstance".} =
  initItemInstance(Item.mReeds)

proc onGraphicsModeChanged(self: ReedBlock, a0: bool, a1: bool, a2: bool) {.impl: "reedblock_onGraphicsModeChanged".} =
  Block_onGraphicsModeChanged(self, a0, a1, a2)
  self.renderLayer = BlockRenderLayer(if self.fancy: 5 else: 6)

proc canBeSilkTouched(self: ReedBlock): bool {.impl: "reedblock_canBeSilkTouched".} =
  false

proc destruct(self: ReedBlock) {.impl: "reedblock_destruct".} =
  Block_destruct(self)

proc isWaterBlocking(self: ReedBlock): bool {.impl: "reedblock_isWaterBlocking".} =
  true
