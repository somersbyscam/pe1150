import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: RailBlock, name: string, id: int32) {.impl: "railblock_construct".} =
  construct(BaseRailBlock(self), name, id, false)

proc getVariant(self: RailBlock, a0: int32): int32 {.impl: "railblock_getVariant".} =
  int32(stateGet(self.getBlockState(BlockStateBlockStates(0x20)), a0 and 0xff) > 5)

proc destruct(self: RailBlock) {.impl: "railblock_destruct".} =
  Block_destruct(self)
