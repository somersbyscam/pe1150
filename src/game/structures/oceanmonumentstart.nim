import api, structurestypes

proc construct(self: OceanMonumentStart) {.impl: "oceanmonumentstart_construct".} =
  self.isCreated = false

proc postProcess(self: OceanMonumentStart, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentstart_postProcess".} =
  if not self.isCreated:
    self.pieces.setLen(0)
    self.createMonument(region.getDimension2(), random, self.chunkX, self.chunkZ)
  StructureStart_postProcess(self, region, random, box)

proc createMonument(self: OceanMonumentStart, dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "oceanmonumentstart_createMonument".} =
  let level = dimension.getLevel()
  random.setSeed(level.getSeed())
  let fx = random.nextFloat()
  let fz = random.nextFloat()
  let mx = cast[uint32](ftoi64(float32(chunkX) * fx) and 0xffffffff'i64)
  let mz = cast[uint32](ftoi64(float32(chunkZ) * fz) and 0xffffffff'i64)
  random.setSeed(level.getSeed() xor mx xor mz)
  var direction = cast[int32]((random.genrand_int32() and 3) + 2)
  self.pieces.add(newMonumentBuilding(random, ((chunkX shl 4) or 8) -% 0x1d, ((chunkZ shl 4) or 8) -% 0x1d, direction))
  self.calculateBoundingBox()
  self.isCreated = true

proc addAdditionalSaveData(self: OceanMonumentStart, tag: CompoundTag) {.impl: "oceanmonumentstart_addAdditionalSaveData".} =
  tag.putBoolean("iscreated", self.isCreated)

proc readAdditionalSaveData(self: OceanMonumentStart, tag: CompoundTag) {.impl: "oceanmonumentstart_readAdditionalSaveData".} =
  self.isCreated = tag.getBoolean("iscreated")

proc construct(self: OceanMonumentStart, dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "oceanmonumentstart_constructV2".} =
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  self.isCreated = false
  self.createMonument(dimension, random, chunkX, chunkZ)

proc destruct(self: OceanMonumentStart) {.impl: "oceanmonumentstart_destruct".} =
  discard

proc getType(self: OceanMonumentStart): StructureFeatureType {.impl: "oceanmonumentstart_getType".} =
  StructureFeatureType(4)
