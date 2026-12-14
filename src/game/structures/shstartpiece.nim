import api, structurestypes
proc construct(self: SHStartPiece) {.impl: "shstartpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 0xff
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.isSource = false
  self.pendingChildren = @[]
  self.imposedPiece = ""
  self.lastPlaced = ""
  self.pieceWeights = @[]

proc construct(self: SHStartPiece, genDepth: int32, random: var Random, x: int32, z: int32) {.impl: "shstartpiece_constructV2".} =
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.isSource = true
  self.orientation = int32(random.genrand_int32() and 3)
  self.boundingBox = BoundingBox(x0: x, y0: 64, z0: z, x1: x + 4, y1: 74, z1: z + 4)
  self.pendingChildren = @[]
  self.imposedPiece = ""
  self.lastPlaced = ""
  self.pieceWeights = @[]

proc destruct(self: SHStartPiece) {.impl: "shstartpiece_destruct".} =
  discard

proc getType(self: SHStartPiece): StructurePieceType {.impl: "shstartpiece_getType".} =
  sptSHPortalRoom
