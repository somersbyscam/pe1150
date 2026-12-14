import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: WallBlock, name: string, id: int32, a2: Material) {.impl: "wallblock_construct".} =
  construct(Block(self), name, id, a2)
  self.setSolid(false)
  self.properties = BlockProperty(0x80)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc construct(self: WallBlock, name: string, id: int32, a2: Block) {.impl: "wallblock_constructV2".} =
  construct(Block(self), name, id, a2.material)
  discard Block_setDestroyTime(self, a2.getDestroySpeed())
  self.setSolid(false)
  self.properties = BlockProperty(0x80)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getVariant(self: WallBlock, a0: int32): int32 {.impl: "wallblock_getVariant".} =
  typeof(result)(ord(a0 == 1))

proc buildDescriptionName(self: WallBlock, aux: uint8): string {.impl: "wallblock_buildDescriptionName".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  var s = self.descriptionId
  s.add "."
  s.add WallBlock.COBBLE_NAMES[if v < 2: int(v) else: 0]
  s.add ".name"
  I18n.get(s)

proc getVisualShape(self: WallBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "wallblock_getVisualShape".} =
  let north = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
  let south = self.connectsTo(region, pos, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
  let west = self.connectsTo(region, pos, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
  let east = self.connectsTo(region, pos, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
  var top = WallBlock.POST_HEIGHT
  var z0 = if not north: 0.25'f32 else: 0'f32
  var z1 = if not south: 0.75'f32 else: 1'f32
  var x1 = if not east: 0.75'f32 else: 1'f32
  var x0 = 0'f32
  if not west:
    x0 = 0.25'f32
  if not west and north and south and not east:
    top = 0.8125'f32
    x1 = 0.6875'f32
    x0 = 0.3125'f32
  elif not north:
    if not south:
      if not west:
        z0 = 0.25'f32
        z1 = 0.75'f32
        x0 = 0.25'f32
      else:
        if east:
          top = 0.8125'f32
          z1 = 0.6875'f32
          z0 = 0.3125'f32
        x0 = 0'f32
    else:
      z0 = 0.25'f32
      z1 = 1'f32
  else:
    z0 = 0'f32
  bufferAABB.set(x0, 0'f32, z0, x1, top, z1)
  bufferAABB

proc canProvideSupport(self: WallBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: BlockSupportType): bool {.impl: "wallblock_canProvideSupport".} =
  (int32(a3) or 2) == 2 and a2 == 1

proc getAABB(self: WallBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "wallblock_getAABB".} =
  bufferAABB = self.getVisualShape(region, pos, bufferAABB, false)
  bufferAABB.max.y = if not isClipping: 1.5'f32 else: 1'f32
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc connectsTo(self: WallBlock, region: BlockSource, a1: BlockPos, a2: BlockPos): bool {.impl: "wallblock_connectsTo".} =
  let blk = region.getBlock(a2)
  if blk.blockId.value == self.blockId.value:
    return true
  if blk.hasProperty(BlockProperty(0x10)):
    let v = stateGet(blk.getBlockState(BlockStateBlockStates(0xc)), region.getData(a2)) or 2'u32
    if a1.z == a2.z and v == 2:
      return true
    if v == 3 and a1.x == a2.x:
      return true
  let mat = blk.material
  if not mat.isSolidBlocking():
    return false
  if not blk.hasProperty(BlockProperty(0x200000)):
    return false
  not mat.isType(MaterialType(0x18))

proc getSpawnResourcesAuxValue(self: WallBlock, aux: uint8): uint8 {.impl: "wallblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc shouldRenderFace(self: WallBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "wallblock_shouldRenderFace".} =
  if a2 == 0:
    return Block_shouldRenderFace(self, a0, a1, 0, a3)
  true

proc canBeSilkTouched(self: WallBlock): bool {.impl: "wallblock_canBeSilkTouched".} =
  false

proc destruct(self: WallBlock) {.impl: "wallblock_destruct".} =
  Block_destruct(self)
