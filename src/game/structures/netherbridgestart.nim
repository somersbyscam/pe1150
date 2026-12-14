import api

proc construct(self: NetherBridgeStart) {.impl: "netherbridgestart_construct".} =
  discard

proc construct(self: NetherBridgeStart, dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "netherbridgestart_constructV2".} =
  self.boundingBox = BoundingBox()
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  self.pieces = @[]
  let start = newNBStartPiece(random, (chunkX shl 4) or 2, (chunkZ shl 4) or 2)
  self.pieces.add(start)
  start.addChildren(start, self.pieces, random)
  while start.pendingChildren.len != 0:
    let n = start.pendingChildren.len
    let idx = int(random.genrand_int32() mod uint32(n))
    let piece = start.pendingChildren[idx]
    start.pendingChildren.delete(idx)
    piece.addChildren(start, self.pieces, random)
  self.calculateBoundingBox()
  self.moveInsideHeights(addr random, 48, 70)

proc destruct(self: NetherBridgeStart) {.impl: "netherbridgestart_destruct".} =
  discard

proc getType(self: NetherBridgeStart): StructureFeatureType {.impl: "netherbridgestart_getType".} =
  StructureFeatureType(2)
