import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: WaterlilyBlock, name: string, id: int32) {.impl: "waterlilyblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.015625'f32, z: 1'f32))
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getColor(self: WaterlilyBlock, a0: int32): int32 {.impl: "waterlilyblock_getColor".} =
  0xffffff

proc getColor(self: WaterlilyBlock, a0: BlockSource, a1: BlockPos): int32 {.impl: "waterlilyblock_getColorV2".} =
  0xffffff

proc mayPlaceOn(self: WaterlilyBlock, other: Block): bool {.impl: "waterlilyblock_mayPlaceOn".} =
  other.isType(Block.mStillWater)

proc canSurvive(self: WaterlilyBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "waterlilyblock_canSurvive".} =
  if a1.y < 0 or a1.y >= int32(a0.maxHeight):
    return false
  let fb = a0.getBlockAndData(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z))
  let below = Block.mBlocks[fb.id.value]
  if not below.isNil:
    if below.material.isType(MaterialType(5)):
      return stateGet(below.getBlockState(BlockStateBlockStates(0x15)), fb.data) == 0
  below.material.isType(MaterialType(0x12))

proc getAABB(self: WaterlilyBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "waterlilyblock_getAABB".} =
  Block_getAABB(self, region, pos, bufferAABB, 0, false, 0)

proc entityInside(self: WaterlilyBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "waterlilyblock_entityInside".} =
  if a2.hasCategory(EntityCategory(0x20100)):
    a2.velocity.x = a2.velocity.x * 0.5'f32
    a2.velocity.y = a2.velocity.y * 0.5'f32
    a2.velocity.z = 0.5'f32 * a2.velocity.z
    self.spawnResources(a0, a1, 0, 1'f32, 0)
    discard a0.setBlockAndData(a1, FullBlock.AIR, 3, nil)

proc destruct(self: WaterlilyBlock) {.impl: "waterlilyblock_destruct".} =
  Block_destruct(self)
