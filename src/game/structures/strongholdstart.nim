import api, structurestypes
proc construct(self: StrongholdStart, dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "strongholdstart_construct".} =
  self.boundingBox = BoundingBox()
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  self.pieces = @[]
  let start = newSHStartPiece(0, random, (chunkX shl 4) or 2, (chunkZ shl 4) or 2)
  self.pieces.add(start)
  start.pieceWeights = @[
    PieceWeight(name: "Straight", weight: 40, placeCount: 0, maxPlaceCount: 0, minDepth: 0, allowInRow: false),
    PieceWeight(name: "PrisonHall", weight: 5, placeCount: 0, maxPlaceCount: 5, minDepth: 0, allowInRow: false),
    PieceWeight(name: "LeftTurn", weight: 20, placeCount: 0, maxPlaceCount: 0, minDepth: 0, allowInRow: false),
    PieceWeight(name: "RightTurn", weight: 20, placeCount: 0, maxPlaceCount: 0, minDepth: 0, allowInRow: false),
    PieceWeight(name: "RoomCrossing", weight: 10, placeCount: 0, maxPlaceCount: 6, minDepth: 0, allowInRow: false),
    PieceWeight(name: "StraightStairsDown", weight: 5, placeCount: 0, maxPlaceCount: 5, minDepth: 0, allowInRow: false),
    PieceWeight(name: "StairsDown", weight: 5, placeCount: 0, maxPlaceCount: 5, minDepth: 0, allowInRow: false),
    PieceWeight(name: "FiveCrossing", weight: 5, placeCount: 0, maxPlaceCount: 4, minDepth: 0, allowInRow: false),
    PieceWeight(name: "ChestCorridor", weight: 5, placeCount: 0, maxPlaceCount: 4, minDepth: 0, allowInRow: false),
    PieceWeight(name: "Library", weight: 10, placeCount: 0, maxPlaceCount: 2, minDepth: 5, allowInRow: false),
    PieceWeight(name: "PortalRoom", weight: 10, placeCount: 0, maxPlaceCount: 1, minDepth: 6, allowInRow: false)]
  start.addChildren(start, self.pieces, random)
  while start.pendingChildren.len != 0:
    let n = start.pendingChildren.len
    let idx = int(random.genrand_int32() mod uint32(n))
    let piece = start.pendingChildren[idx]
    start.pendingChildren.delete(idx)
    piece.addChildren(start, self.pieces, random)
  self.calculateBoundingBox()
  self.moveToLevel(random, int32(dimension.seaLevel) - 5)
  self.valid = true

proc addAdditionalSaveData(self: StrongholdStart, tag: CompoundTag) {.impl: "strongholdstart_addAdditionalSaveData".} =
  StructureStart_addAdditionalSaveData(self, tag)
  tag.putBoolean("Valid", self.valid)

proc readAdditionalSaveData(self: StrongholdStart, tag: CompoundTag) {.impl: "strongholdstart_readAdditionalSaveData".} =
  StructureStart_readAdditionalSaveData(self, tag)
  self.valid = tag.getBoolean("Valid")

proc destruct(self: StrongholdStart) {.impl: "strongholdstart_destruct".} =
  discard

proc isValid(self: StrongholdStart): bool {.impl: "strongholdstart_isValid".} =
  self.valid

proc getType(self: StrongholdStart): StructureFeatureType {.impl: "strongholdstart_getType".} =
  StructureFeatureType(5)
