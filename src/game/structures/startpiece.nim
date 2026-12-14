import api, structurestypes

proc getPieceWeights(self: StartPiece): ptr seq[PieceWeight] {.impl: "startpiece_getPieceWeights".} =
  addr self.pieceWeights

proc construct(self: StartPiece, biomeSource: BiomeSource, genDepth: int32, random: var Random, x: int32, z: int32, weights: var seq[PieceWeight], size: int32, abandoned: bool) {.impl: "startpiece_construct".} =
  self.horizPos = -1
  self.orientation = int32(random.genrand_int32() and 3'u32)
  self.boundingBox = BoundingBox(x0: x, y0: 0x40, z0: z, x1: x + 5, y1: 0x4e, z1: z + 5)
  self.biomeSource = biomeSource
  self.pieceWeights = weights
  self.size = size
  self.isAbandoned = abandoned
  let biome = biomeSource.getBiome(x, z)
  self.isDesert = biome == Biome.desertHills or biome == Biome.desert
  self.isSavannah = biome == Biome.savanna or biome == Biome.savannaMutated or
    biome == Biome.savannaRock or biome == Biome.savannaRockMutated
  self.isTaiga = biome == Biome.iceFlats or biome == Biome.taiga or biome == Biome.taigaCold or
    biome == Biome.taigaColdHills or biome == Biome.taigaColdMutated

proc getBiomeSource(self: StartPiece): BiomeSource {.impl: "startpiece_getBiomeSource".} =
  self.biomeSource

proc addChildren(self: StartPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "startpiece_addChildren".} =
  let st = StartPiece(start)
  let b = self.boundingBox
  discard self.generateAndAddRoadPiece(st, pieces, random, b.x0 - 1, b.y1 - 4, b.z0 + 1, 1, self.genDepth)
  discard self.generateAndAddRoadPiece(st, pieces, random, b.x1 + 1, b.y1 - 4, b.z0 + 1, 3, self.genDepth)
  discard self.generateAndAddRoadPiece(st, pieces, random, b.x0 + 1, b.y1 - 4, b.z0 - 1, 2, self.genDepth)
  discard self.generateAndAddRoadPiece(st, pieces, random, b.x0 + 1, b.y1 - 4, b.z1 + 1, 0, self.genDepth)

proc destruct(self: StartPiece) {.impl: "startpiece_destruct".} =
  self.pieceWeights.setLen(0)

proc getType(self: StartPiece): StructurePieceType {.impl: "startpiece_getType".} =
  sptStartPiece
