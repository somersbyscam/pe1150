import api, structurestypes

proc construct(self: NBStartPiece) {.impl: "nbstartpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 0xff
  self.genDepth = 0
  self.lastPlaced = ""
  self.bridgeWeights = @[]
  self.castleWeights = @[]
  self.pendingChildren = @[]

proc construct(self: NBStartPiece, random: var Random, x: int32, z: int32) {.impl: "nbstartpiece_constructV2".} =
  self.genDepth = 0
  self.orientation = int32(random.genrand_int32() and 3)
  self.boundingBox = BoundingBox(x0: x, y0: 64, z0: z, x1: x + 18, y1: 73, z1: z + 18)
  self.lastPlaced = ""
  self.pendingChildren = @[]
  self.bridgeWeights = @[
    PieceWeight(name: "BridgeStraight", weight: 30, placeCount: 0, maxPlaceCount: 0, minDepth: 0, allowInRow: true),
    PieceWeight(name: "BridgeCrossing", weight: 10, placeCount: 0, maxPlaceCount: 4, minDepth: 0, allowInRow: false),
    PieceWeight(name: "RoomCrossing", weight: 10, placeCount: 0, maxPlaceCount: 4, minDepth: 0, allowInRow: false),
    PieceWeight(name: "StairsRoom", weight: 10, placeCount: 0, maxPlaceCount: 3, minDepth: 0, allowInRow: false),
    PieceWeight(name: "MonsterThrone", weight: 5, placeCount: 0, maxPlaceCount: 2, minDepth: 0, allowInRow: false),
    PieceWeight(name: "CastleEntrance", weight: 5, placeCount: 0, maxPlaceCount: 1, minDepth: 0, allowInRow: false)]
  self.castleWeights = @[
    PieceWeight(name: "CastleSmallCorridorPiece", weight: 25, placeCount: 0, maxPlaceCount: 0, minDepth: 0, allowInRow: true),
    PieceWeight(name: "CastleSmallCorridorCrossingPiece", weight: 15, placeCount: 0, maxPlaceCount: 5, minDepth: 0, allowInRow: false),
    PieceWeight(name: "CastleSmallCorridorRightTurnPiece", weight: 5, placeCount: 0, maxPlaceCount: 10, minDepth: 0, allowInRow: false),
    PieceWeight(name: "CastleSmallCorridorLeftTurnPiece", weight: 5, placeCount: 0, maxPlaceCount: 10, minDepth: 0, allowInRow: false),
    PieceWeight(name: "CastleCorridorStairsPiece", weight: 10, placeCount: 0, maxPlaceCount: 3, minDepth: 0, allowInRow: true),
    PieceWeight(name: "CastleCorridorTBalconyPiece", weight: 7, placeCount: 0, maxPlaceCount: 2, minDepth: 0, allowInRow: false),
    PieceWeight(name: "CastleStalkRoom", weight: 5, placeCount: 0, maxPlaceCount: 2, minDepth: 0, allowInRow: false)]

proc addAdditionalSaveData(self: NBStartPiece, tag: CompoundTag) {.impl: "nbstartpiece_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: NBStartPiece, tag: CompoundTag) {.impl: "nbstartpiece_readAdditionalSaveData".} =
  discard

proc destruct(self: NBStartPiece) {.impl: "nbstartpiece_destruct".} =
  discard

proc getType(self: NBStartPiece): StructurePieceType {.impl: "nbstartpiece_getType".} =
  sptNBStartPiece
