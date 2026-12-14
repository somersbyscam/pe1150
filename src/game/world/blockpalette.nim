import api

proc construct(self: var BlockPalette) {.impl: "blockpalette_construct".} =
  self.blocks = initHashMap[int32, FullBlock](10)

proc clearMap(self: var BlockPalette) {.impl: "blockpalette_clearMap".} =
  self.blocks.clear()

proc getSize(self: var BlockPalette): int32 {.impl: "blockpalette_getSize".} =
  int32(self.blocks.len)

proc addMapping(self: var BlockPalette, id: int32, blk: FullBlock) {.impl: "blockpalette_addMapping".} =
  self.blocks[id] = blk

proc getBlock(self: var BlockPalette, id: int32): FullBlock {.impl: "blockpalette_getBlock".} =
  self.blocks.getOrDefault(id, FullBlock.AIR)

proc getId(self: var BlockPalette, blk: FullBlock): int32 {.impl: "blockpalette_getId".} =
  for id, known in self.blocks.pairs:
    if known.id.value == blk.id.value and known.data == blk.data:
      return id
  let id = int32(self.blocks.len)
  self.blocks[id] = blk
  id
