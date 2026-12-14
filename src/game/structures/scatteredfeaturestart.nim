import api, structurestypes

proc construct(self: ScatteredFeatureStart) {.impl: "scatteredfeaturestart_construct".} =
  discard

proc construct(self: ScatteredFeatureStart, chunkX: int32, chunkZ: int32) {.impl: "scatteredfeaturestart_constructV2".} =
  self.chunkX = chunkX
  self.chunkZ = chunkZ

proc construct(self: ScatteredFeatureStart, dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "scatteredfeaturestart_constructV3".} =
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  let biomeSource = localBiomeSource(dimension)
  let x = chunkX *% 16
  let z = chunkZ *% 16
  let biome = biomeSource.getBiome(BlockPos(x: x + 8, y: 0, z: z + 8))
  if biome != nil:
    let id = biome.id
    if id == biomeId(jungle) or id == biomeId(jungleHills):
      self.pieces.add(newJunglePyramidPiece(x, z))
    elif id == biomeId(swampland) or id == biomeId(swamplandMutated):
      self.pieces.add(newSwamplandHut(x, z))
    elif id == biomeId(desert) or id == biomeId(desertHills):
      self.pieces.add(newDesertPyramidPiece(x, z))
    elif id == biomeId(iceFlats) or id == biomeId(taigaCold):
      self.pieces.add(newIgloo(x, z))
  self.calculateBoundingBox()

proc destruct(self: ScatteredFeatureStart) {.impl: "scatteredfeaturestart_destruct".} =
  StructureStart_destruct(self)

proc getType(self: ScatteredFeatureStart): StructureFeatureType {.impl: "scatteredfeaturestart_getType".} =
  StructureFeatureType(6)
