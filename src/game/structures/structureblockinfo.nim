import api

proc construct(self: var StructureBlockInfo, pos: BlockPos, tag: CompoundTag, blk: FullBlock) {.impl: "structureblockinfo_construct".} =
  self.pos = pos
  self.blk = blk
  self.tag = tag.clone()

proc construct(self: var StructureBlockInfo, other: StructureBlockInfo) {.impl: "structureblockinfo_constructV2".} =
  self.pos = other.pos
  self.blk = other.blk
  self.tag = other.tag.clone()
