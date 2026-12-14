import api

proc construct(self: var StructureEntityInfo, pos: Vec3, blockPos: BlockPos, tag: CompoundTag) {.impl: "structureentityinfo_construct".} =
  self.pos = pos
  self.blockPos = blockPos
  self.tag = tag.clone()

proc construct(self: var StructureEntityInfo, other: StructureEntityInfo) {.impl: "structureentityinfo_constructV2".} =
  self.pos = other.pos
  self.blockPos = other.blockPos
  self.tag = other.tag.clone()
