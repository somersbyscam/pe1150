import api

proc getBlock(self: FullBlock): Block {.impl: "fullblock_getBlock".} =
  Block.mBlocks[int(self.id.value)]
