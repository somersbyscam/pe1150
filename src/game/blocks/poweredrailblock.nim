import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: PoweredRailBlock, name: string, id: int32) {.impl: "poweredrailblock_construct".} =
  construct(BaseRailBlock(self), name, id, true)

proc getVariant(self: PoweredRailBlock, a0: int32): int32 {.impl: "poweredrailblock_getVariant".} =
  cast[int32](stateGet(self.getBlockState(BlockStateBlockStates(0x1f)), a0 and 0xff))

proc onRedstoneUpdate(self: PoweredRailBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "poweredrailblock_onRedstoneUpdate".} =
  if a0.getLevel2().isClientSide():
    return
  var fb = a0.getBlockAndData(a1)
  let st = self.getBlockState(BlockStateBlockStates(0x1f))
  if a2 < 1:
    fb.data = uint8(not st.getMask() and 0xff) and fb.data
  else:
    fb.data = (uint8(not st.getMask() and 0xff) and fb.data) or uint8((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
  let system = a0.getDimension2().getCircuitSystem()
  system.lockGraph = true
  discard a0.setBlockAndData(a1, fb, 3, nil)
  system.lockGraph = false

proc destruct(self: PoweredRailBlock) {.impl: "poweredrailblock_destruct".} =
  Block_destruct(self)
