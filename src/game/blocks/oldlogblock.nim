import api

proc construct(self: OldLogBlock, name: string, id: int32) {.impl: "oldlogblock_construct".} =
  construct(LogBlock(self), name, id)

proc getResource(self: OldLogBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "oldlogblock_getResource".} =
  int32(Block.mLog.blockId.value)

proc buildDescriptionName(self: OldLogBlock, aux: uint8): string {.impl: "oldlogblock_buildDescriptionName".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  let v = (uint32(aux) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  let names = ["oak", "spruce", "birch", "jungle"]
  var s = Block.BLOCK_DESCRIPTION_PREFIX
  s.add "log."
  s.add names[if v < 4: int(v) else: 0]
  s.add ".name"
  I18n.get(s)

proc destruct(self: OldLogBlock) {.impl: "oldlogblock_destruct".} =
  Block_destruct(self)
