import api

proc construct(self: var ChunkBlockPos, pos: BlockPos) {.impl: "chunkblockpos_construct".} =
  self.x = uint8(pos.x and 0xf)
  self.z = uint8(pos.z and 0xf)
  self.y = cast[int16](uint16(cast[uint32](pos.y) and 0xffff'u32))

proc `+`(self: ChunkBlockPos, pos: BlockPos): BlockPos {.impl: "chunkblockpos_operator".} =
  BlockPos(x: int32(self.x) +% pos.x, y: int32(self.y) +% pos.y, z: int32(self.z) +% pos.z)
