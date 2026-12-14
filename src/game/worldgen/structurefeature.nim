import api
import game/worldgen/worldgentypes

proc destruct(self: StructureFeature) {.impl: "structurefeature_destruct".} =
  discard

proc addFeature(self: StructureFeature, chunk: LevelChunk, dimension: Dimension, random: var Random, x: int32, z: int32) {.impl: "structurefeature_addFeature".} =
  discard random.genrand_int32()
  let key = ChunkPos(x: x, z: z)
  if not self.isFeatureChunk(dimension.getBiomes().getLocal(), random, key):
    return
  threadMutexLock(addr self.cacheMutex)
  if key in self.cachedStructures:
    threadMutexUnlock(addr self.cacheMutex)
    return
  self.cachedStructures.emplace(key, nil)
  let start = self.createStructureStart(dimension, random, key)
  let slot = self.cachedStructures.getPtr(key)
  if slot != nil:
    slot[] = start
  threadMutexUnlock(addr self.cacheMutex)

proc postProcess(self: StructureFeature, region: BlockSource, random: var Random, chunkX: int32, chunkZ: int32): bool {.impl: "structurefeature_postProcess".} =
  threadMutexLock(addr self.cacheMutex)
  let x16 = chunkX * 16
  let z16 = chunkZ * 16
  var id = self.cachedStructures.firstNode()
  while id != 0:
    let start = self.cachedStructures.nodeVal(id)
    if start.isValid() and x16 <= start.boundingBox.x1 and start.boundingBox.x0 <= x16 + 0x10 and
        z16 <= start.boundingBox.z1 and start.boundingBox.z0 <= z16 + 0x10:
      let box = BoundingBox(x0: x16, y0: 1, z0: z16, x1: x16 or 0xf, y1: 0x200, z1: z16 or 0xf)
      let r = start.postProcess(region, random, box)
      result = result or r
    id = self.cachedStructures.nextNode(id)
  threadMutexUnlock(addr self.cacheMutex)

proc postProcessMobsAt(self: StructureFeature, region: BlockSource, chunkX: int32, chunkZ: int32, random: var Random) {.impl: "structurefeature_postProcessMobsAt".} =
  let box = BoundingBox(x0: chunkX, y0: 1, z0: chunkZ, x1: chunkX + 0x10, y1: 0x200, z1: chunkZ + 0x10)
  threadMutexLock(addr self.cacheMutex)
  var id = self.cachedStructures.firstNode()
  while id != 0:
    let start = self.cachedStructures.nodeVal(id)
    if start.isValid():
      let b = start.boundingBox
      if box.x0 <= b.x1 and b.x0 <= box.x1 and box.z0 <= b.z1 and b.z0 <= box.z1 and
          box.y0 <= b.y1 and b.y0 <= box.y1:
        start.postProcessMobsAt(region, random, box)
    id = self.cachedStructures.nextNode(id)
  threadMutexUnlock(addr self.cacheMutex)

proc isInsideFeature(self: StructureFeature, x: int32, y: int32, z: int32): bool {.impl: "structurefeature_isInsideFeature".} =
  self.getStructureAt(x, y, z) != nil

proc getStructureAt(self: StructureFeature, x: int32, y: int32, z: int32): StructureStart {.impl: "structurefeature_getStructureAt".} =
  threadMutexLock(addr self.cacheMutex)
  var id = self.cachedStructures.firstNode()
  while id != 0:
    let start = self.cachedStructures.nodeVal(id)
    if start.isValid() and x <= start.boundingBox.x1 and start.boundingBox.x0 <= x and
        z <= start.boundingBox.z1 and start.boundingBox.z0 <= z:
      for piece in start.pieces:
        let b = piece.boundingBox
        if b.x0 <= x and x <= b.x1 and b.z0 <= z and z <= b.z1 and b.y0 <= y and y <= b.y1:
          threadMutexUnlock(addr self.cacheMutex)
          return start
    id = self.cachedStructures.nextNode(id)
  threadMutexUnlock(addr self.cacheMutex)
  nil

proc getGuesstimatedFeaturePositions(self: StructureFeature): seq[BlockPos] {.impl: "structurefeature_getGuesstimatedFeaturePositions".} =
  discard

proc setRandomSeedFor(T: typedesc[StructureFeature], random: var Random, x: int32, z: int32, salt: int32, biomeSource: BiomeSource) {.impl: "structurefeature_setRandomSeedFor".} =
  random.setSeed(cast[uint32](z) * 0xf1565bd5'u32 + cast[uint32](x) * 0x9939f508'u32 +
    cast[uint32](salt) + biomeSource.seed)

proc isInsideBoundingFeature(self: StructureFeature, x: int32, y: int32, z: int32): bool {.impl: "structurefeature_isInsideBoundingFeature".} =
  threadMutexLock(addr self.cacheMutex)

  var id = self.cachedStructures.firstNode()
  while id != 0:
    let start = self.cachedStructures.nodeVal(id)
    if start.isValid():
      let b = start.boundingBox
      let inside = not (b.x1 < x) and not (x < b.x0) and not (b.z1 < z) and b.z0 <= z
      threadMutexUnlock(addr self.cacheMutex)
      return inside
    id = self.cachedStructures.nextNode(id)
  threadMutexUnlock(addr self.cacheMutex)
  false

proc getNearestGeneratedFeature(self: StructureFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "structurefeature_getNearestGeneratedFeature".} =
  var cp: ChunkPos
  construct(cp, outPos)
  var rng = initRandom()
  var r = 0'i32
  while true:
    for dx in -r .. r:
      for dz in -r .. r:
        if not (dx == -r or dx == r or dz == -r or dz == r):
          continue
        let c = ChunkPos(x: cp.x + dx, z: cp.z + dz)
        if self.isFeatureChunk(region.getDimension2().getBiomes().getLocal(), rng, c):
          outPos = initBlockPos(c, 0x40)
          return true
    r = r + 1
    if 1000 < r:
      return false

proc findNearestFeaturePositionBySpacing(T: typedesc[StructureFeature], region: BlockSource, feature: StructureFeature, origin: BlockPos, outPos: var BlockPos, spacing: int32, separation: int32, salt: int32, tiltedSpacing: bool, maxRadius: int32, skipExisting: bool): bool {.impl: "structurefeature_findNearestFeaturePositionBySpacing".} =
  let ox = origin.x
  let oz = origin.z
  var rng = initRandom()
  if not (-1 < maxRadius):
    return false
  let span = cast[uint32](spacing - separation)
  template cell(v: int32): int32 =
    (v - (ashr(v, 31) and (spacing - 1))) div spacing
  var r = 0'i32
  while true:
    block ring:
      for i in -r .. r:
        let gx0 = i * spacing + ashr(ox, 4)
        for j in -r .. r:
          if not (j == r or j == -r or i == r or i == -r):
            continue
          let gz0 = j * spacing + ashr(oz, 4)
          let gx = cell(gx0)
          let gz = cell(gz0)
          var rng2 = initRandom()
          rng2.setSeed(cast[uint32](gx) * 0x9939f508'u32 + cast[uint32](salt) +
            cast[uint32](gz) * 0xf1565bd5'u32 + region.getDimension2().getBiomes().getLocal().seed)
          var a = 0'u32
          var b = 0'u32
          if spacing != separation:
            a = rng2.genrand_int32() mod span
            b = rng2.genrand_int32() mod span
          if tiltedSpacing:
            var c = 0'u32
            var d = 0'u32
            if spacing != separation:
              c = rng2.genrand_int32() mod span
              d = rng2.genrand_int32() mod span
            a = cast[uint32](cast[int32](b + a) div 2)
            b = cast[uint32](cast[int32](c + d) div 2)
          let cz = cast[int32](b) + gz * spacing
          let cx = cast[int32](a) + gx * spacing
          LargeFeature.setupChunkSeed(region.getLevel2().getSeed(), rng, cx, cz)
          discard rng.genrand_int32()
          if feature.isFeatureChunk(region.getDimension2().getBiomes().getLocal(), rng, ChunkPos(x: cx, z: cz)):
            if not skipExisting or region.getChunk(cx, cz) == nil:
              outPos = BlockPos(x: (cx * 16) or 8, y: 0x40, z: (cz * 16) or 8)
              return true
          elif r == 0:
            break ring
    let more = r < maxRadius
    r = r + 1
    if not more: break
  false

proc getStructureTag(self: StructureFeature): CompoundTag {.impl: "structurefeature_getStructureTag".} =
  threadMutexLock(addr self.cacheMutex)
  result = newCompoundTag()
  if self.cachedStructures.len == 0:
    threadMutexUnlock(addr self.cacheMutex)
    return
  let list = newListTag()
  var id = self.cachedStructures.firstNode()
  while id != 0:
    let key = self.cachedStructures.nodeKey(id)
    list.add(self.cachedStructures.nodeVal(id).createTag(key.x, key.z))
    id = self.cachedStructures.nextNode(id)
  result.put("structures", list)
  threadMutexUnlock(addr self.cacheMutex)

proc readStructureTag(self: StructureFeature, tag: CompoundTag, level: Level) {.impl: "structurefeature_readStructureTag".} =
  threadMutexLock(addr self.cacheMutex)
  self.cachedStructures.clear()
  let list = tag.getList("structures")
  if list == nil:
    threadMutexUnlock(addr self.cacheMutex)
    return
  var i = 0'u32
  while cast[int32](i) < list.size():
    let ct = list.getCompound(i)
    var start: StructureStart
    case ct.getInt("ID")
    of 1: start = newEndCityStart()
    of 2: start = newNetherBridgeStart()
    of 3: start = MineshaftStart()
    of 4: start = newOceanMonumentStart()
    of 5: start = StrongholdStart(valid: false)
    of 6: start = newScatteredFeatureStart()
    of 8: start = newWoodlandMansionStart()
    else: start = VillageStart(valid: false)
    start.load(ct, level)
    let key = ChunkPos(x: start.chunkX, z: start.chunkZ)
    self.cachedStructures.emplace(key, nil)
    let slot = self.cachedStructures.getPtr(key)
    if slot != nil:
      slot[] = start
    i = i + 1
  threadMutexUnlock(addr self.cacheMutex)
