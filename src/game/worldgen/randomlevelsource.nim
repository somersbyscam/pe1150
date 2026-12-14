import gamemath
import api
import game/worldgen/worldgentypes

proc f32(bits: uint32): float32 {.inline.} = cast[float32](bits)

proc getLocal(self: RandomLevelSource): ref RandomLevelSourceLocal =
  self.threadData.getLocal()

proc newNoise(random: var Random, levels: int32): ref PerlinNoise =
  new result
  construct(result[], random, levels, 0)

proc construct(self: RandomLevelSource, dimension: Dimension, seed: uint32, legacyDevice: bool) {.impl: "randomlevelsource_construct".} =
  construct(ChunkSource(self), dimension, 16)
  self.legacyDevice = legacyDevice
  construct(self.threadData, proc (): ref RandomLevelSourceLocal {.closure, raises: [].} =
    new(result))
  self.villageFeature = newVillageFeature()
  self.strongholdFeature = newStrongholdFeature(self.villageFeature)
  self.scatteredFeature = newRandomScatteredLargeFeature()
  self.mineshaftFeature = MineshaftFeature()
  construct(LargeFeature(self.mineshaftFeature))
  self.monsterRoomFeature = newMonsterRoomFeature()
  self.oceanMonumentFeature = newOceanMonumentFeature()
  self.woodlandMansionFeature = newWoodlandMansionFeature(self)
  var random: Random
  random.setSeed(seed)
  self.minLimitPerlinNoise = newNoise(random, 16)
  self.maxLimitPerlinNoise = newNoise(random, 16)
  self.mainPerlinNoise = newNoise(random, 8)
  new self.surfaceNoise
  construct(self.surfaceNoise[], random, 4)
  self.scaleNoise = newNoise(random, 10)
  self.depthNoise = newNoise(random, 16)
  self.forestNoise = newNoise(random, 8)
  for i in 0'i32 ..< 5:
    let sq = (i - 2) * (i - 2)
    let outer = 10.0'f32 / sqrt(float32(sq + 4) + 0.20000000298023224'f32)
    let inner = 10.0'f32 / sqrt(float32(sq + 1) + 0.20000000298023224'f32)
    self.biomeWeights[i] = outer
    self.biomeWeights[5 + i] = inner
    self.biomeWeights[10 + i] = 10.0'f32 / sqrt(float32(sq) + 0.20000000298023224'f32)
    self.biomeWeights[15 + i] = inner
    self.biomeWeights[20 + i] = outer

proc destruct(self: RandomLevelSource) {.impl: "randomlevelsource_destruct".} =
  discard

proc prepareHeights(self: RandomLevelSource, blocks: var BlockVolume, x: int32, z: int32) {.impl: "randomlevelsource_prepareHeights".} =
  let biomeSource = self.getDimension().getBiomes().getLocal()
  var biomes: array[100, Biome]
  biomeSource.fillRawBiomeData(addr biomes[0], x * 4 - 2, z * 4 - 2)
  var heights: array[425, float32]
  self.getHeights(addr heights[0], addr biomes[0], x shl 2, 0, z shl 2)
  let height = cast[uint32](blocks.height)
  let shift = uint32(cast[uint8](ftoi(ln(float32(float64(height))) * 1.4426950216293335'f32)))
  let arr = volBlocks(blocks)
  let stone = Block.mStone.blockId.value
  let water = Block.mStillWater.blockId.value
  let sea = int32(self.getDimension().seaLevel)
  template put(idx: uint32, v: float32, yy: int32) =
    if not (v > 0.0'f32):
      arr[idx] = (if yy < sea: water else: 0'u8)
    else:
      arr[idx] = stone
  for cx in 0'i32 ..< 4:
    for cz in 0'i32 ..< 4:
      let c00 = (cz + cx * 5) * 17
      let c01 = c00 + 17
      let c10 = (cx * 5 + 5 + cz) * 17
      let c11 = c10 + 17
      for cy in 0'i32 ..< 16:
        var v00 = heights[c00 + cy]
        var v01 = heights[c01 + cy]
        var v10 = heights[c10 + cy]
        var v11 = heights[c11 + cy]
        let d00 = (heights[c00 + cy + 1] - v00) * 0.125'f32
        let d01 = (heights[c01 + cy + 1] - v01) * 0.125'f32
        let d10 = (heights[c10 + cy + 1] - v10) * 0.125'f32
        let d11 = (heights[c11 + cy + 1] - v11) * 0.125'f32
        for sy in 0'i32 ..< 8:
          let yy = sy + cy * 8
          let stepA = (v10 - v00) * 0.25'f32
          let stepB = (v11 - v01) * 0.25'f32
          var a = v00
          var b = v01
          for sx in 0'i32 ..< 4:
            var idx = (cast[uint32](cx * 4 + sx) shl ((shift + 4) and 0x1f)) or cast[uint32](yy) or
              (cast[uint32](cz * 4) shl (shift and 0x1f))
            let zStep = (b - a) * 0.25'f32
            var v = a
            put(idx, v, yy)
            idx += height
            v = v + zStep
            put(idx, v, yy)
            idx += height
            v = v + zStep
            put(idx, v, yy)
            idx += height
            v = v + zStep
            put(idx, v, yy)
            a = a + stepA
            b = b + stepB
          v00 = v00 + d00
          v01 = v01 + d01
          v10 = v10 + d10
          v11 = v11 + d11

proc getHeights(self: RandomLevelSource, buffer: ptr float32, biomes: ptr Biome, x: int32, y: int32, z: int32) {.impl: "randomlevelsource_getHeights".} =
  let outp = cast[ptr UncheckedArray[float32]](buffer)
  let bio = cast[ptr UncheckedArray[Biome]](biomes)
  var depthRegion: array[85, float32]
  var mainRegion, minRegion, maxRegion: array[425, float32]
  self.depthNoise[].getRegion(addr depthRegion[0], Vec2(x: float32(x), y: float32(z)), 5, 5,
    Vec2(x: 200.0'f32, y: 200.0'f32), 0.5'f32)
  let origin = Vec3(x: float32(x), y: float32(y), z: float32(z))
  self.mainPerlinNoise[].getRegion(addr mainRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x4108e1e5'u32), y: f32(0x4088e1e5'u32), z: f32(0x4108e1e5'u32)))

  self.minLimitPerlinNoise[].getRegion(addr minRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x442b1a5e'u32), y: f32(0x4455e0f6'u32), z: f32(0x442b1a5e'u32)))
  self.maxLimitPerlinNoise[].getRegion(addr maxRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x442b1a5e'u32), y: f32(0x442b1a5e'u32), z: f32(0x442b1a5e'u32)))
  for ox in 0'i32 ..< 5:
    for oz in 0'i32 ..< 5:
      let col = ox * 5 + oz
      let center = (oz + 2) * 10 + ox + 2
      let centerDepth = bio[center].depth
      var scaleAcc = 0.0'f32
      var depthAcc = 0.0'f32
      var wAcc = 0.0'f32
      for k in 0'i32 ..< 3:
        let mid = bio[center + k - 1]
        let lo = bio[center + k - 1 - 10]
        let hi = bio[center + k - 1 + 10]
        var wLo = self.biomeWeights[6 + k] / (lo.depth + 2.0'f32)
        if centerDepth < lo.depth: wLo = wLo * 0.5'f32
        var wMid = self.biomeWeights[11 + k] / (mid.depth + 2.0'f32)
        if centerDepth < mid.depth: wMid = wMid * 0.5'f32
        var wHi = self.biomeWeights[16 + k] / (hi.depth + 2.0'f32)
        if centerDepth < hi.depth: wHi = wHi * 0.5'f32
        scaleAcc = (hi.scale * wHi + (mid.scale * wMid + scaleAcc)) + lo.scale * wLo
        depthAcc = (hi.depth * wHi + (mid.depth * wMid + depthAcc)) + lo.depth * wLo
        wAcc = (wHi + (wMid + wAcc)) + wLo
      let inv = 1.0'f32 / wAcc
      let scaleN = scaleAcc * inv
      let depthN = depthAcc * inv
      let noise = depthRegion[col]
      let nPos = noise * f32(0x3903126f'u32)
      let nNeg = noise * f32(0xb81d4952'u32)
      let d = if not (nPos >= 0.0'f32): nNeg else: nPos
      let scale = scaleN * 0.8999999761581421'f32 + 0.10000000149011612'f32
      let depthB = depthN * 0.5'f32 + -0.125'f32
      let t = d * 3.0'f32 + -2.0'f32
      var dd: float32
      if t >= 0.0'f32:
        dd = (if t < 1.0'f32: t else: 1.0'f32) * 0.125'f32
      else:
        let u = d * 1.5'f32 + -1.0'f32
        dd = (if u > -1.0'f32: u else: -1.0'f32) * f32(0x3eb6db6e'u32)
      let negBase = (depthB + dd * 0.20000000298023224'f32) * -4.25'f32 + -8.5'f32
      for yy in 0'i32 ..< 16:
        let i = col * 17 + yy

        let r = rcpss(scale)
        let r1 = (1.0'f32 - scale * r) * r + r
        var d8 = r1 * ((float32(yy) + negBase) * 12.0'f32)
        if not (d8 >= 0.0'f32): d8 = d8 * 4.0'f32
        let lo = minRegion[i] * 0.00390625'f32
        let hi = maxRegion[i] * 0.001953125'f32
        let tt = mainRegion[i] * 0.05000000074505806'f32 + 0.5'f32
        var v: float32
        if tt >= 0.0'f32 and 1.0'f32 < tt:
          v = hi
        elif not (tt >= 0.0'f32):
          v = lo
        else:
          v = (hi - lo) * tt + lo
        v = v - d8
        if yy > 13:
          let kf = float32(yy - 13)
          v = (1.0'f32 - kf * 0.3333333432674408'f32) * v - kf * 3.3333334922790527'f32
        outp[i] = v
      outp[col * 17 + 16] = -10.0'f32

proc buildSurfaces(self: RandomLevelSource, threadData: var RandomLevelSourceLocal, blocks: var BlockVolume, chunk: LevelChunk, pos: ChunkPos) {.impl: "randomlevelsource_buildSurfaces".} =
  let origin = initVec3(initBlockPos(pos, 0))
  discard self.surfaceNoise[].getRegion(addr threadData.surface[0], Vec2(x: origin.x, y: origin.z), 16, 16,
    Vec2(x: 0.125'f32, y: 0.125'f32), 1.0'f32, 0.5'f32)
  for x in 0'u8 ..< 16'u8:
    for z in 0'u8 ..< 16'u8:
      let cbp = ChunkBlockPos(x: x, z: z, y: 0)
      let m = chunk.getMin()
      let p = BlockPos(x: m.x + int32(x), y: m.y, z: m.z + int32(z))
      let biome = chunk.getBiome(cbp)
      let noise = threadData.surface[int(z * 16 + x)]
      biome.buildSurfaceAt(threadData.random, blocks, p, noise, self.getDimension().seaLevel)

proc requestChunk(self: RandomLevelSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "randomlevelsource_requestChunk".} =
  if int32(mode) != 0:
    return newLevelChunk(self.dimension, pos, false)
  nil

proc loadChunk(self: RandomLevelSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "randomlevelsource_loadChunk".} =
  let pos = chunk.getPosition()
  let td = self.getLocal()
  td.random.setSeed(cast[uint32](pos.z) * 0x7ebe2d5'u32 + cast[uint32](pos.x) * 0x14609048'u32)
  zeroMem(addr td.blocks[0], 0x8000)
  zeroMem(addr td.data[0], 0x4000)
  var vol = initBlockVolume(addr td.blocks[0], 0x8000, addr td.data[0], 0x4000, 16, 128, 16)
  let biomeSource = self.getDimension().getBiomes().getLocal()
  biomeSource.fillBiomeData(chunk, chunk.getMin().x, chunk.getMin().z)
  self.prepareHeights(vol, pos.x, pos.z)
  self.buildSurfaces(td[], vol, chunk, pos)
  if not self.legacyDevice:
    td.caveFeature.apply(vol, chunk, self.getDimension(), td.random)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), cast[int16](vol.height))
  chunk.setAllBlockData(Buffer_span_NibblePair(data: vol.data, dataEnd: vol.dataEnd), cast[int16](vol.height))
  chunk.recomputeHeightMap(false)
  if chunk.getGenerator() == nil:
    chunk.setGenerator(self)
  discard chunk.changeState(ChunkState(1), ChunkState(2))

proc postProcessLocked(self: RandomLevelSource, neighborhood: ChunkViewSource, chunk: LevelChunk): bool =
  let cpos = chunk.getPosition()
  let region = newBlockSource(ChunkSource(neighborhood).getLevel(), ChunkSource(neighborhood).getDimension(),
    neighborhood, false, true)
  var tickQueue: BlockTickingQueue
  construct(tickQueue.random)
  tickQueue.currentTick = Tick(t: 1)
  region.setTickingQueue(tickQueue)
  let biome = region.getBiome(chunk.getMax())
  let td = self.getLocal()
  let x16 = cast[uint32](cpos.x * 16)
  let z16 = cast[uint32](cpos.z * 16)
  template reseed(a, b: untyped) =
    td.random.setSeed(self.level.getSeed())
    let a = td.random.genrand_int32() shr 1 or 1
    let b = td.random.genrand_int32() shr 1 or 1
    td.random.setSeed((cast[uint32](cpos.z) * b + cast[uint32](cpos.x) * a) xor self.level.getSeed())
  reseed(a0, b0)
  var lava = true
  if not (Biome.desert.id == biome.id or Biome.desertHills.id == biome.id or
      (td.random.genrand_int32() and 3) != 0):
    let r1 = td.random.genrand_int32()
    let r2 = td.random.genrand_int32()
    let r3 = td.random.genrand_int32()
    if not ((r2 and 0x7f) < 0x3c and self.legacyDevice):
      lava = false
      let p = BlockPos(x: cast[int32]((x16 or 3) + r1 mod 9), y: cast[int32](r2 and 0x7f),
        z: cast[int32]((z16 or 3) + r3 mod 9))
      let lake = newLakeFeature(Block.mStillWater.blockId)
      discard LakeFeature_place(lake, region, p, td.random)
  if lava and not self.legacyDevice and (td.random.genrand_int32() and 7) == 0:
    let r1 = td.random.genrand_int32()
    let r2 = td.random.genrand_int32()
    let r3 = td.random.genrand_int32()
    let yy = r3 mod (r2 mod 0x78 + 8)
    let r4 = td.random.genrand_int32()
    if yy > 0x3b and (yy < 0x40 or td.random.genrand_int32() mod 10 == 0):
      let p = BlockPos(x: cast[int32]((x16 or 3) + r1 mod 9), y: cast[int32](yy),
        z: cast[int32]((z16 or 3) + r4 mod 9))
      let lake = newLakeFeature(Block.mStillLava.blockId)
      discard LakeFeature_place(lake, region, p, td.random)
  self.villageFeature.apply(chunk, self.getDimension(), td.random)
  if not self.legacyDevice:
    self.mineshaftFeature.apply(chunk, self.getDimension(), td.random)
    self.strongholdFeature.apply(chunk, self.getDimension(), td.random)
    self.scatteredFeature.apply(chunk, self.getDimension(), td.random)
    self.oceanMonumentFeature.apply(chunk, self.getDimension(), td.random)
    self.woodlandMansionFeature.apply(chunk, self.getDimension(), td.random)
  reseed(a1, b1)
  var changed = self.villageFeature.postProcess(region, td.random, cpos.x, cpos.z)
  if not self.legacyDevice:
    let c1 = self.mineshaftFeature.postProcess(region, td.random, cpos.x, cpos.z)
    let c2 = self.strongholdFeature.postProcess(region, td.random, cpos.x, cpos.z)
    let c3 = self.scatteredFeature.postProcess(region, td.random, cpos.x, cpos.z)
    let c4 = self.oceanMonumentFeature.postProcess(region, td.random, cpos.x, cpos.z)
    let c5 = self.woodlandMansionFeature.postProcess(region, td.random, cpos.x, cpos.z)
    changed = changed or c1 or c2 or c3 or c4 or c5
    for i in 0 ..< 8:
      let r1 = td.random.genrand_int32()
      let r2 = td.random.genrand_int32()
      let r3 = td.random.genrand_int32()
      let p = BlockPos(x: cast[int32](((r1 and 0xf) or x16) + 8), y: cast[int32](r2 and 0x7f),
        z: cast[int32](((r3 and 0xf) or z16) + 8))
      discard MonsterRoomFeature_place(self.monsterRoomFeature, region, p, td.random)
  for i in 0'i32 ..< 16:
    for j in 0'i32 ..< 16:
      var p = region.getTopRainBlockPos(BlockPos(x: i + cast[int32](x16), y: 0, z: cast[int32](z16) + j))
      p.y = p.y - 1
      if region.shouldFreezeIgnoreNeighbors(p):
        discard region.setBlockAndData(p, FullBlock(id: Block.mIce.blockId, data: 0), 2, nil)
  td.random.setSeed((cast[uint32](cpos.z) * b1 + cast[uint32](cpos.x) * a1) xor self.level.getSeed())
  biome.decorate(region, td.random, chunk.getMin(), self.legacyDevice, f32(0x7f7fffff'u32))
  self.fixWaterAlongEdges(chunk, region, tickQueue)
  if chunk.checkSeasonsPostProcessDirty():
    chunk.recomputeHeightMap(false)
    discard chunk.applySeasonsPostProcess(region)
  tickQueue.tickAllPendingTicks(region)
  if changed:
    chunk.setUnsaved()
  region.destruct()
  true

proc postProcess(self: RandomLevelSource, neighborhood: ChunkViewSource): bool {.impl: "randomlevelsource_postProcess".} =
  let area = neighborhood.getArea()
  let pos = ChunkPos(x: area.bounds.min.x + 1, z: area.bounds.min.z + 1)
  let chunk = neighborhood.getExistingChunk(pos)
  var owns = PostprocessingManager.instance.tryLock(chunk.getPosition())
  if owns.toBool():
    result = self.postProcessLocked(neighborhood, chunk)
  owns.destruct()

proc fixWaterAlongEdges(self: RandomLevelSource, chunk: LevelChunk, region: BlockSource, tickQueue: var BlockTickingQueue) {.impl: "randomlevelsource_fixWaterAlongEdges".} =
  let still = Block.mStillWater.blockId
  let flowing = Block.mFlowingWater.blockId
  for ex in 0'i32 ..< 16:
    for ez in 0'i32 ..< 16:
      if not (ex == 0 or ex == 15 or ez == 0 or ez == 15):
        continue
      let m = chunk.getMin()
      var p = BlockPos(x: ex + m.x, y: m.y, z: ez + m.z)
      let top = int32(region.getHeightmap(p))
      var prevDry = true
      while p.y < top:
        var dry = true
        if region.getBlockID(p).value == still.value:
          dry = false
          if prevDry:
            discard region.setBlockAndData(p, FullBlock(id: flowing, data: 0), 0, nil)
            tickQueue.add(region, p, flowing, 1, 0)
        prevDry = dry
        p.y = p.y + 1

proc postProcessMobsAt(self: RandomLevelSource, region: BlockSource, x: int32, z: int32, random: var Random) {.impl: "randomlevelsource_postProcessMobsAt".} =
  self.villageFeature.postProcessMobsAt(region, x, z, random)
  self.scatteredFeature.postProcessMobsAt(region, x, z, random)
  self.mineshaftFeature.postProcessMobsAt(region, x, z, random)
  self.oceanMonumentFeature.postProcessMobsAt(region, x, z, random)
  self.woodlandMansionFeature.postProcessMobsAt(region, x, z, random)

proc gatherStats(self: RandomLevelSource): string {.impl: "randomlevelsource_gatherStats".} =
  "RandomLevelSource"

proc getMobsAt(self: RandomLevelSource, region: BlockSource, kind: EntityType, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "randomlevelsource_getMobsAt".} =
  if EntityClassTree.isTypeInstanceOf(kind, EntityType(0xb00)):
    if self.oceanMonumentFeature.isInsideFeature(pos.x, pos.y, pos.z):
      return addr self.oceanMonumentFeature.monumentEnemies
    let list = self.scatteredFeature.getEnemiesAt(pos)
    if list[].len != 0:
      return list
  ChunkSource_getMobsAt(self, region, kind, pos)

proc getFeatureTypeAt(self: RandomLevelSource, pos: BlockPos): StructureFeatureType {.impl: "randomlevelsource_getFeatureTypeAt".} =
  if self.oceanMonumentFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(4)
  if self.mineshaftFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(3)
  if self.strongholdFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(5)
  if self.villageFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(7)
  if self.scatteredFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(6)
  if self.woodlandMansionFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(8)
  StructureFeatureType(0)

proc findNearestFeature(self: RandomLevelSource, feature: StructureFeatureType, region: BlockSource, pos: BlockPos, output: var BlockPos): bool {.impl: "randomlevelsource_findNearestFeature".} =
  case int32(feature)
  of 3: self.mineshaftFeature.getNearestGeneratedFeature(region, pos, output)
  of 4: OceanMonumentFeature_getNearestGeneratedFeature(self.oceanMonumentFeature, region, pos, output)
  of 5: StrongholdFeature_getNearestGeneratedFeature(self.strongholdFeature, region, pos, output)
  of 6: RandomScatteredLargeFeature_getNearestGeneratedFeature(self.scatteredFeature, region, pos, output)
  of 7: VillageFeature_getNearestGeneratedFeature(self.villageFeature, region, pos, output)
  of 8: WoodlandMansionFeature_getNearestGeneratedFeature(self.woodlandMansionFeature, region, pos, output)
  else: false

proc getStructureTag(self: RandomLevelSource): CompoundTag {.impl: "randomlevelsource_getStructureTag".} =
  result = newCompoundTag()
  result.putCompound("village", self.villageFeature.getStructureTag())
  result.putCompound("stronghold", self.strongholdFeature.getStructureTag())
  result.putCompound("scattered", self.scatteredFeature.getStructureTag())
  result.putCompound("mineshaft", self.mineshaftFeature.getStructureTag())
  result.putCompound("oceans", self.oceanMonumentFeature.getStructureTag())
  result.putCompound("mansion", self.woodlandMansionFeature.getStructureTag())

proc readStructureTag(self: RandomLevelSource, tag: CompoundTag) {.impl: "randomlevelsource_readStructureTag".} =
  var t = tag.getCompound("village")
  if t != nil: self.villageFeature.readStructureTag(t, self.getLevel())
  t = tag.getCompound("stronghold")
  if t != nil: self.strongholdFeature.readStructureTag(t, self.getLevel())
  t = tag.getCompound("scattered")
  if t != nil: self.scatteredFeature.readStructureTag(t, self.getLevel())
  t = tag.getCompound("mineshaft")
  if t != nil: self.mineshaftFeature.readStructureTag(t, self.getLevel())
  t = tag.getCompound("oceans")
  if t != nil: self.oceanMonumentFeature.readStructureTag(t, self.getLevel())
  t = tag.getCompound("mansion")
  if t != nil: self.woodlandMansionFeature.readStructureTag(t, self.getLevel())
