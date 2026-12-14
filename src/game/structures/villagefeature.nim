import api, structurestypes

proc construct(self: VillageFeature) {.impl: "villagefeature_construct".} =
  construct(LargeFeature(self))
  self.spacing = 0x28
  self.minSeparation = 0xc
  self.radius = 4
  self.allowedBiomes.add(biomeId(plains))
  self.allowedBiomes.add(biomeId(desert))
  self.allowedBiomes.add(biomeId(savanna))
  self.allowedBiomes.add(biomeId(iceFlats))

proc getNearestGeneratedFeature(self: VillageFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "villagefeature_getNearestGeneratedFeature".} =
  let cx = ashr(origin.x, 4)
  let cz = ashr(origin.z, 4)
  var chunkRandom = initRandom()
  var ring = 0'i32
  while true:
    var dx = 0 -% ring
    while true:
      var dz = 0 -% ring
      while true:
        if dx == 0 -% ring or dx == ring or dz == 0 -% ring or dz == ring:
          let px = dx +% cx
          let pz = cz +% dz
          let ax = if px < 0: (px +% 1) -% self.spacing else: px
          let az = if pz < 0: (pz +% 1) -% self.spacing else: pz
          var placement = initRandom()
          StructureFeature.setRandomSeedFor(placement, ax, az, 0x9e7f70, localBiomeSource(region.getDimension2()))
          let spacing = self.spacing
          var fx = ax -% ax mod spacing
          let baseZ = az -% az mod spacing
          var rz = 0'u32
          let span = spacing -% self.minSeparation
          if span != 0:
            fx = cast[int32](placement.genrand_int32() mod cast[uint32](span)) +% fx
            let span2 = self.spacing -% self.minSeparation
            if span2 != 0:
              rz = placement.genrand_int32() mod cast[uint32](span2)
          let fz = cast[int32](rz) +% baseZ
          LargeFeature.setupChunkSeed(region.getLevel2().getSeed(), chunkRandom, fx, fz)
          discard chunkRandom.genrand_int32()
          if self.isFeatureChunk(localBiomeSource(region.getDimension2()), chunkRandom, ChunkPos(x: fx, z: fz)):
            outPos = BlockPos(x: (fx shl 4) or 8, y: 0x40, z: (fz shl 4) or 8)
            return true
        let last = dz
        dz = dz +% 1
        if not (last < ring):
          break
      let last = dx
      dx = dx +% 1
      if not (last < ring):
        break
    ring = ring +% 1
    if ring >= 0x65:
      break
  false

proc isFeatureChunk(self: VillageFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "villagefeature_isFeatureChunk".} =
  let x = chunkPos.x
  let z = chunkPos.z
  var ax = x
  if x < 0:
    ax = (x +% 1) -% self.spacing
  let spacing = self.spacing
  var az = (z +% 1) -% spacing
  if z >= 0:
    az = z

  StructureFeature.setRandomSeedFor(random, ax, az, 0x9e7f70, biomeSource)
  let sp = self.spacing
  var fx = (ax div spacing) *% sp
  var rz = 0'i32
  if sp -% self.minSeparation != 0:
    fx = int32(random.genrand_int32() mod cast[uint32](sp -% self.minSeparation)) +% fx
    if self.spacing -% self.minSeparation != 0:
      rz = int32(random.genrand_int32() mod cast[uint32](self.spacing -% self.minSeparation))
  if x == fx and z == (az div spacing) *% sp +% rz:
    return biomeSource.containsOnly((x shl 4) or 8, (z shl 4) or 8, 0, self.allowedBiomes)
  false

proc createStructureStart(self: VillageFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "villagefeature_createStructureStart".} =
  newVillageStart(localBiomeSource(dimension), random, chunkPos.x, chunkPos.z, 0)

proc destruct(self: VillageFeature) {.impl: "villagefeature_destruct".} =
  StructureFeature_destruct(self)

proc getFeatureName(self: VillageFeature): string {.impl: "villagefeature_getFeatureName".} =
  "Village"
