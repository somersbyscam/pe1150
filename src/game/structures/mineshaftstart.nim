import api, structurestypes

proc construct(self: MineshaftStart, dimension: Dimension, random: var Random, chunkPos: ChunkPos) {.impl: "mineshaftstart_construct".} =
  self.chunkX = chunkPos.x
  self.chunkZ = chunkPos.z
  let biomes = localBiomeSource(dimension)
  let biome = biomes.getBiome(initBlockPos(chunkPos, 0))
  let isMesa = int32(biome.biomeType) == 8
  var data = initMineshaftData(isMesa)
  let room = newMineshaftRoom(data, 0, random, (chunkPos.x shl 4) or 2, (chunkPos.z shl 4) or 2)
  self.pieces.add(room)
  room.addChildren(room, self.pieces, random)
  self.calculateBoundingBox()
  let seaLevel = int32(dimension.seaLevel)
  if isMesa:
    let half = ((self.boundingBox.y1 + 1) - self.boundingBox.y0) div 2
    let dy = ((seaLevel + 5) - self.boundingBox.y1) + half
    self.boundingBox.y0 += dy
    self.boundingBox.y1 = half + 5 + seaLevel
    for i in 0 ..< self.pieces.len:
      self.pieces[i].moveBoundingBox(0, dy, 0)
  else:
    self.moveToLevel(random, seaLevel - 10)

proc moveToSurface(self: MineshaftStart, seaLevel: int16) {.impl: "mineshaftstart_moveToSurface".} =
  let half = ((self.boundingBox.y1 + 1) - self.boundingBox.y0) div 2
  let dy = ((int32(seaLevel) + 5) - self.boundingBox.y1) + half
  self.boundingBox.y0 += dy
  self.boundingBox.y1 = int32(seaLevel) + 5 + half
  for i in 0 ..< self.pieces.len:
    self.pieces[i].moveBoundingBox(0, dy, 0)

proc destruct(self: MineshaftStart) {.impl: "mineshaftstart_destruct".} =
  StructureStart_destruct(self)

proc getType(self: MineshaftStart): StructureFeatureType {.impl: "mineshaftstart_getType".} =
  StructureFeatureType(3)
