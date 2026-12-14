import api

proc hasProperty(self: BlockID, prop: BlockProperty): bool {.impl: "blockid_hasProperty".} =
  (uint32(prop) and uint32(Block.mBlocks[int(self.value)].getProperties())) != 0
