import api, structurestypes

proc destruct(self: NetherBridgeFeature) {.impl: "netherbridgefeature_destruct".} =
  discard

proc construct(self: NetherBridgeFeature) {.impl: "netherbridgefeature_construct".} =
  construct(LargeFeature(self))
  self.mutex = 0
  var blaze: MobSpawnerData
  construct(blaze, EntityType(0xb2b), 10, 2, 3, nil, nil, true)
  self.bridgeEnemies.add(blaze)
  var pigman: MobSpawnerData
  construct(pigman, EntityType(0x10b24), 5, 4, 4, nil, nil, true)
  self.bridgeEnemies.add(pigman)
  var skeleton: MobSpawnerData
  construct(skeleton, EntityType(0xb2a), 3, 4, 4, nil, nil, true)
  self.bridgeEnemies.add(skeleton)
  var wither: MobSpawnerData
  construct(wither, EntityType(0x110b22), 10, 4, 4, nil, nil, true)
  self.bridgeEnemies.add(wither)

proc getFeatureName(self: NetherBridgeFeature): string {.impl: "netherbridgefeature_getFeatureName".} =
  "Fortress"

proc getBridgeEnemies(self: NetherBridgeFeature): ptr seq[MobSpawnerData] {.impl: "netherbridgefeature_getBridgeEnemies".} =
  var rnd: Random
  construct(rnd)
  let last = self.bridgeEnemies.len - 1
  if rnd.genrand_int32() mod 10 < 2:
    self.bridgeEnemies[last].entityType = EntityType(0x110b22)
  else:
    self.bridgeEnemies[last].entityType = EntityType(0x110b30)
  addr self.bridgeEnemies

proc isFeatureChunk(self: NetherBridgeFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "netherbridgefeature_isFeatureChunk".} =
  threadMutexLock(addr self.mutex)
  defer: threadMutexUnlock(addr self.mutex)
  let x = chunkPos.x
  let z = cast[uint32](chunkPos.z)
  random.setSeed(((z and 0xfffffff0'u32) xor cast[uint32](x shr 4)) xor biomeSource.seed)
  discard random.genrand_int32()
  let r = random.genrand_int32()
  if r mod 3'u32 == 0:
    let r2 = random.genrand_int32()
    if x == int32(r2 and 7'u32) + 4 + (x shr 4) * 0x10:
      let r3 = random.genrand_int32()
      return chunkPos.z == int32((z and 0xfffffff0'u32) or 4'u32) + int32(r3 and 7'u32)
  false

proc clearCachedBuildings(self: NetherBridgeFeature) {.impl: "netherbridgefeature_clearCachedBuildings".} =
  self.cachedStructures.clear()

proc createStructureStart(self: NetherBridgeFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "netherbridgefeature_createStructureStart".} =
  newNetherBridgeStart(dimension, random, chunkPos.x, chunkPos.z)
