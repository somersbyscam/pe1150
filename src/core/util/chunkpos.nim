import gamemath
import api

proc construct(self: var ChunkPos, pos: BlockPos) {.impl: "chunkpos_construct".} =
  self.x = pos.x shr 4
  self.z = pos.z shr 4

proc construct(self: var ChunkPos, v: Vec3) {.impl: "chunkpos_constructV2".} =
  self.x = ftoi(floor(v.x)) shr 4
  self.z = ftoi(floor(v.z)) shr 4

proc distanceToSqr(self: ChunkPos, entity: Entity): float32 {.impl: "chunkpos_distanceToSqr".} =
  let dx = float32((self.x shl 4) or 8) - entity.pos.x
  let dz = float32((self.z shl 4) or 8) - entity.pos.z
  dz * dz + dx * dx

proc getMiddleBlockPosition(self: ChunkPos, y: int32): BlockPos {.impl: "chunkpos_getMiddleBlockPosition".} =
  BlockPos(x: (self.x shl 4) or 8, y: y, z: (self.z shl 4) or 8)
