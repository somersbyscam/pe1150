import api

proc construct(self: NewLogBlock, name: string, id: int32) {.impl: "newlogblock_construct".} =
  construct(LogBlock(self), name, id)

proc getResource(self: NewLogBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "newlogblock_getResource".} =
  int32(Block.mLog2.blockId.value)

proc buildDescriptionName(self: NewLogBlock, aux: uint8): string {.impl: "newlogblock_buildDescriptionName".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  let v = (uint32(aux) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  let names = ["acacia", "big_oak"]
  var s = Block.BLOCK_DESCRIPTION_PREFIX
  s.add "log."
  s.add names[if v < 2: int(v) else: 0]
  s.add ".name"
  I18n.get(s)

proc destruct(self: NewLogBlock) {.impl: "newlogblock_destruct".} =
  Block_destruct(self)
