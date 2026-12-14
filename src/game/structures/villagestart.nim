import api, structurestypes

proc makeWeight(name: string, weight: int32, maxPlaceCount: int32): PieceWeight =
  PieceWeight(name: name, weight: weight, placeCount: 0, maxPlaceCount: maxPlaceCount, minDepth: 0, allowInRow: false)

proc construct(self: VillageStart, biomeSource: BiomeSource, random: var Random, chunkX: int32, chunkZ: int32, size: int32) {.impl: "villagestart_construct".} =
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  var weights: seq[PieceWeight]
  let s2 = size + 2
  weights.add(makeWeight("SimpleHouse", 4, Math.nextInt(random, s2, size * 2 + 4)))
  weights.add(makeWeight("SmallTemple", 0x14, Math.nextInt(random, size, size + 1)))
  weights.add(makeWeight("BookHouse", 0x14, Math.nextInt(random, size, s2)))
  weights.add(makeWeight("SmallHut", 3, Math.nextInt(random, s2, size * 3 + 5)))
  weights.add(makeWeight("PigHouse", 0xf, Math.nextInt(random, size, s2)))
  weights.add(makeWeight("DoubleFarmland", 3, Math.nextInt(random, size + 1, size + 4)))
  weights.add(makeWeight("Farmland", 3, Math.nextInt(random, s2, size * 2 + 4)))
  weights.add(makeWeight("Smithy", 0xf, Math.nextInt(random, 0, size + 1)))
  weights.add(makeWeight("TwoRoomHouse", 8, Math.nextInt(random, size, size * 2 + 3)))
  var i = 0
  while i < weights.len:
    if weights[i].maxPlaceCount == 0:
      weights.delete(i)
    else:
      inc i
  var seeded: Random
  seeded.setSeed(random.seed)
  let abandoned = seeded.genrand_int32() mod 0x32'u32 == 0
  let start = newStartPiece(biomeSource, 0, random, (chunkX shl 4) or 2, (chunkZ shl 4) or 2, weights, size, abandoned)
  self.pieces.add(start)
  start.addChildren(start, self.pieces, random)
  while true:
    while start.pendingRoads.len != 0:
      var k = 0
      if start.pendingRoads.len != 0:
        k = int(random.genrand_int32() mod uint32(start.pendingRoads.len))
      let piece = start.pendingRoads[k]
      start.pendingRoads.delete(k)
      piece.addChildren(start, self.pieces, random)
    if start.pendingHouses.len == 0:
      break
    var k = 0
    k = int(random.genrand_int32() mod uint32(start.pendingHouses.len))
    let piece = start.pendingHouses[k]
    start.pendingHouses.delete(k)
    piece.addChildren(start, self.pieces, random)
  self.calculateBoundingBox()
  self.valid = true

proc addAdditionalSaveData(self: VillageStart, tag: CompoundTag) {.impl: "villagestart_addAdditionalSaveData".} =
  StructureStart_addAdditionalSaveData(self, tag)
  tag.putBoolean("Valid", self.valid)

proc readAdditionalSaveData(self: VillageStart, tag: CompoundTag) {.impl: "villagestart_readAdditionalSaveData".} =
  StructureStart_readAdditionalSaveData(self, tag)
  self.valid = tag.getBoolean("Valid")

proc destruct(self: VillageStart) {.impl: "villagestart_destruct".} =
  StructureStart_destruct(self)

proc isValid(self: VillageStart): bool {.impl: "villagestart_isValid".} =
  self.valid

proc getType(self: VillageStart): StructureFeatureType {.impl: "villagestart_getType".} =
  StructureFeatureType(7)
