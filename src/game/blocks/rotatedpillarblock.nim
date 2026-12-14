import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: RotatedPillarBlock, name: string, id: int32, a2: Material) {.impl: "rotatedpillarblock_construct".} =
  construct(Block(self), name, id, a2)
  self.properties = BlockProperty(int32(self.properties) or 0x100000)

proc asItemInstance(self: RotatedPillarBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "rotatedpillarblock_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  initItemInstance(int32(self.blockId.value), 1, int32((stateGet(st, aux and 0xff) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc getVariant(self: RotatedPillarBlock, a0: int32): int32 {.impl: "rotatedpillarblock_getVariant".} =
  int32(stateGet(Block.mQuartzBlock.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff))

proc getType(T: typedesc[RotatedPillarBlock], a0: int32): uint32 {.impl: "rotatedpillarblock_getType".} =
  stateGet(Block.mQuartzBlock.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff)

proc getMappedFace(self: RotatedPillarBlock, a0: int8, a1: int32): int32 {.impl: "rotatedpillarblock_getMappedFace".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a1 and 0xff)
  let face = cast[uint8](a0)
  if v == 2:
    if (face and 0xfe) == 2:
      return 1
  elif v == 1:
    if (face and 0xfe) == 4:
      return 1
  elif v == 0 and face < 2:
    return 1
  5

proc getPlacementDataValue(self: RotatedPillarBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "rotatedpillarblock_getPlacementDataValue".} =
  var axis = 0'u32
  if cast[uint32](int32(a2) - 2) < 4:
    axis = [2'u32, 2, 1, 1][int(a2) - 2]
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  int32((not st.getMask() and cast[uint32](a4) or (axis shl ((st.endBit + 1 - st.numBits) and 0x1f))) and 0xff)

proc destruct(self: RotatedPillarBlock) {.impl: "rotatedpillarblock_destruct".} =
  Block_destruct(self)
