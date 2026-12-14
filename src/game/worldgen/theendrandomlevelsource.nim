import gamemath
import api
import game/worldgen/worldgentypes

proc postProcessLocked(self: TheEndRandomLevelSource, view: ChunkViewSource, chunk: LevelChunk): bool =
  let cpos = chunk.getPosition()
  let region = newBlockSource(ChunkSource(view).getLevel(), ChunkSource(view).getDimension(), view, false, true)
  var tickQueue: BlockTickingQueue
  construct(tickQueue.random)
  region.setTickingQueue(tickQueue)
  let origin = initBlockPos(cpos, 0)
  var random: Random
  random.setSeed(cast[uint32](cpos.z) * 0xf1565bd5'u32 + cast[uint32](cpos.x) * 0x9939f508'u32)
  self.endCityFeature.apply(chunk, self.getDimension(), random)
  random.setSeed(self.level.getSeed())
  let a = random.genrand_int32() shr 1 or 1
  let b = random.genrand_int32() shr 1 or 1
  random.setSeed((cast[uint32](cpos.z) * b + cast[uint32](cpos.x) * a) xor self.level.getSeed())
  let changed = self.endCityFeature.postProcess(region, random, cpos.x, cpos.z)
  let biome = region.getBiome(chunk.getMax())
  biome.decorate(region, random, chunk.getMin(), false, cast[float32](0x7f7fffff'u32))
  if 0x1000'u32 < cast[uint32](cpos.z) * cast[uint32](cpos.z) + cast[uint32](cpos.x) * cast[uint32](cpos.x):
    if not (self.getIslandHeightValue(cpos.x, cpos.z, 1, 1) >= -20.0'f32) and random.genrand_int32() mod 14 == 0:
      let r1 = random.genrand_int32()
      let r2 = random.genrand_int32()
      let r3 = random.genrand_int32()
      let p = BlockPos(x: cast[int32]((r1 and 0xf) + 8) + origin.x, y: cast[int32]((r2 and 0xf) + 0x37) + origin.y,
        z: cast[int32]((r3 and 0xf) + 8) + origin.z)
      let island = EndIslandFeature()
      construct(Feature(island), nil)
      discard EndIslandFeature_place(island, region, p, random)
      if (random.genrand_int32() and 3) == 0:
        discard EndIslandFeature_place(island, region, p, random)
    if 40.0'f32 < self.getIslandHeightValue(cpos.x, cpos.z, 1, 1):
      let count = cast[int32](random.genrand_int32() mod 5)
      var r = random.genrand_int32()
      if count != 0:
        var i = 0'i32
        while true:
          let dx = cast[int32]((r and 0xf) + 8)
          r = random.genrand_int32()
          let dz = cast[int32]((r and 0xf) + 8)
          let top = int32(region.getHeightmap(BlockPos(x: origin.x + dx, y: origin.y, z: origin.z + dz)))
          if 0 < top:
            let p = BlockPos(x: origin.x + dx, y: origin.y + top, z: origin.z + dz)
            if region.isEmptyBlock(p):
              if region.getBlockID(BlockPos(x: p.x, y: top - 1 + origin.y, z: p.z)).value == Block.mEndStone.blockId.value:
                ChorusFlowerBlock.generatePlant(region, p, random, 8)
          i = i + 1
          r = random.genrand_int32()
          if not (i < count): break
      if r mod 700 == 0:
        let dx = cast[int32]((random.genrand_int32() and 0xf) + 8)
        let dz = cast[int32]((random.genrand_int32() and 0xf) + 8)
        let top = int32(region.getHeightmap(BlockPos(x: origin.x + dx, y: origin.y, z: origin.z + dz)))
        if 0 < top:
          let p = BlockPos(x: dx + origin.x, y: origin.y + 3 + top + cast[int32](random.genrand_int32() mod 7), z: dz + origin.z)
          let gateway = EndGatewayFeature()
          construct(Feature(gateway), nil)
          discard EndGatewayFeature_place(gateway, region, p, random)
          let entity = region.getBlockEntity(p)
          if entity != nil and ord(entity.getType()) == 0x18:
            EndGatewayBlockEntity(entity).setExitPosition(self.dimension.getSpawnPos(), true)
  let dim = TheEndDimension(self.dimension)
  let mn = chunk.getMin()
  let mx = chunk.getMax()
  let exitSource = dim.getGatewayChunk(BoundingBox(x0: mn.x, y0: 0, z0: mn.z, x1: mx.x, y1: 0x80, z1: mx.z))
  if exitSource != nil:
    var p = EndGatewayBlockEntity.findValidSpawnInChunk(chunk)
    if p.x == BlockPos.ZERO.x and p.y == BlockPos.ZERO.y and p.z == BlockPos.ZERO.z:
      p = BlockPos(x: exitSource.getExitOrigin().x, y: 0x4b, z: exitSource.getExitOrigin().z)
      let island = EndIslandFeature()
      construct(Feature(island), nil)
      var rng: Random
      rng.setSeed(cast[uint32](p.y) * 0xef88b'u32 + cast[uint32](p.x) * 0x88f9fa'u32 + cast[uint32](p.z))
      discard EndIslandFeature_place(island, region, p, rng)
    let top = EndGatewayBlockEntity.findTallestBlock(region, p, 16'i32, true)
    p = BlockPos(x: top.x, y: top.y + 10, z: top.z)
    let entry = exitSource.getEntryPos()
    let entrySource = dim.getGatewayChunkAt(entry)
    EndGatewayBlockEntity.createExitPortal(region, p, entrySource.getExistingChunk(initChunkPos(entry)), entry)
  tickQueue.tickAllPendingTicks(region)
  if changed:
    chunk.setUnsaved()
  region.destruct()
  true

proc f32(bits: uint32): float32 {.inline.} = cast[float32](bits)

proc getLocal(self: TheEndRandomLevelSource): ref TheEndRandomLevelSourceLocal =
  self.threadData.getLocal()

proc newNoise(random: var Random, levels: int32): ref PerlinNoise =
  new result
  construct(result[], random, levels, 0)

proc construct(self: TheEndRandomLevelSource, dimension: Dimension, seed: uint32) {.impl: "theendrandomlevelsource_construct".} =
  construct(ChunkSource(self), dimension, 16)
  construct(self.threadData, proc (): ref TheEndRandomLevelSourceLocal {.closure, raises: [].} =
    new(result))
  self.endCityFeature = newEndCityFeature(self)
  var random: Random
  random.setSeed(seed)
  self.lPerlinNoise1 = newNoise(random, 16)
  self.lPerlinNoise2 = newNoise(random, 16)
  self.perlinNoise1 = newNoise(random, 8)
  new self.islandNoise
  construct(self.islandNoise[], random)

proc requestChunk(self: TheEndRandomLevelSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "theendrandomlevelsource_requestChunk".} =
  if int32(mode) != 0:
    return newLevelChunk(self.dimension, pos, false)
  nil

proc loadChunk(self: TheEndRandomLevelSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "theendrandomlevelsource_loadChunk".} =
  let pos = chunk.getPosition()
  let td = self.getLocal()
  let biomeSource = self.getDimension().getBiomes().getLocal()
  biomeSource.fillBiomeData(chunk, chunk.getMin().x, chunk.getMin().z)
  zeroMem(addr td.blocks[0], 0x8000)
  var vol = initBlockVolume(addr td.blocks[0], 0x8000, nil, 0, 16, 128, 16)
  self.prepareHeights(vol, pos.x, pos.z)
  self.buildSurfaces(vol, pos)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), cast[int16](vol.height))
  chunk.recomputeHeightMap(false)
  if chunk.getGenerator() == nil:
    chunk.setGenerator(self)
  discard chunk.changeState(ChunkState(1), ChunkState(2))

proc buildSurfaces(self: TheEndRandomLevelSource, blocks: var BlockVolume, pos: ChunkPos) {.impl: "theendrandomlevelsource_buildSurfaces".} =
  let arr = volBlocks(blocks)
  let stone = Block.mStone.blockId.value
  let endStone = Block.mEndStone.blockId.value
  for z in 0 ..< 16:
    for x in 0 ..< 16:
      let col = int(blocks.height) * (z + x * 16)
      var run = -1
      var y = int(blocks.height) - 1
      while y >= 0:
        let b = arr[col + y]
        if Block.mBlocks[b].getMaterial().isType(MaterialType(0)):
          run = -1
        elif b == stone:
          if run == -1:
            arr[col + y] = endStone
            run = 1
          elif run > 0:
            run = run - 1
            arr[col + y] = endStone
        y = y - 1

proc prepareHeights(self: TheEndRandomLevelSource, blocks: var BlockVolume, x: int32, z: int32) {.impl: "theendrandomlevelsource_prepareHeights".} =
  let shift = uint32(cast[uint8](ftoi(ln(float32(float64(cast[uint32](blocks.height)))) * 1.4426950216293335'f32)))
  let stride = 1'u32 shl (shift and 0x1f)
  var heights: array[297, float32]
  self.getHeights(addr heights[0], x * 2, 0, z * 2)
  let arr = volBlocks(blocks)
  let endStone = Block.mEndStone.blockId.value
  for cx in 0'i32 ..< 2:
    for cz in 0'i32 ..< 2:
      let c00 = (cz + cx * 3) * 33
      let c01 = c00 + 33
      let c10 = (cx * 3 + 3 + cz) * 33
      let c11 = c10 + 33
      for cy in 0'i32 ..< 32:
        var v00 = heights[c00 + cy]
        var v01 = heights[c01 + cy]
        var v10 = heights[c10 + cy]
        var v11 = heights[c11 + cy]
        let d01 = (heights[c01 + cy + 1] - v01) * 0.25'f32
        let d00 = (heights[c00 + cy + 1] - v00) * 0.25'f32
        let d11 = (heights[c11 + cy + 1] - v11) * 0.25'f32
        let d10 = (heights[c10 + cy + 1] - v10) * 0.25'f32
        for sy in 0'i32 ..< 4:
          let stepB = (v11 - v01) * 0.125'f32
          let stepA = (v10 - v00) * 0.125'f32
          var a = v00
          var b = v01
          for sx in 0'i32 ..< 8:
            var idx = (cast[uint32](cx * 8 + sx) shl ((shift + 4) and 0x1f)) or cast[uint32](sy + cy * 4) or
              (cast[uint32](cz * 8) shl (shift and 0x1f))
            let zStep = (b - a) * 0.125'f32
            var v = a
            for sz in 0 ..< 8:
              arr[idx] = if 0.0'f32 < v: endStone else: 0'u8
              idx += stride
              v = v + zStep
            b = b + stepB
            a = a + stepA
          v01 = v01 + d01
          v00 = v00 + d00
          v11 = v11 + d11
          v10 = v10 + d10

proc getHeights(self: TheEndRandomLevelSource, buffer: ptr float32, x: int32, y: int32, z: int32) {.impl: "theendrandomlevelsource_getHeights".} =
  let outp = cast[ptr UncheckedArray[float32]](buffer)
  let origin = initVec3(BlockPos(x: x, y: y, z: z))
  var mainRegion, minRegion, maxRegion: array[297, float32]
  self.perlinNoise1[].getRegion(addr mainRegion[0], origin, 3, 33, 3,
    Vec3(x: f32(0x4188e1e5'u32), y: f32(0x4088e1e5'u32), z: f32(0x4188e1e5'u32)))
  self.lPerlinNoise1[].getRegion(addr minRegion[0], origin, 3, 33, 3,
    Vec3(x: f32(0x44ab1a5e'u32), y: f32(0x442b1a5e'u32), z: f32(0x44ab1a5e'u32)))
  self.lPerlinNoise2[].getRegion(addr maxRegion[0], origin, 3, 33, 3,
    Vec3(x: f32(0x44ab1a5e'u32), y: f32(0x442b1a5e'u32), z: f32(0x44ab1a5e'u32)))
  for ox in 0'i32 ..< 3:
    for oz in 0'i32 ..< 3:
      let col = (ox * 3 + oz) * 33
      let base = self.getIslandHeightValue(x div 2, z div 2, ox, oz) + -8.0'f32
      for yy in 0'i32 ..< 32:
        let i = col + yy
        let t = mainRegion[i] * 0.05000000074505806'f32 + 0.5'f32
        let lo = minRegion[i] * 0.001953125'f32
        var v: float32
        if not (t < 0.0'f32) and 1.0'f32 < t:
          v = maxRegion[i] * 0.001953125'f32
        elif t < 0.0'f32:
          v = lo
        else:
          v = t * 0.001953125'f32 * (maxRegion[i] - minRegion[i]) + lo
        v = v + base
        if 14 < yy:
          let f = float32(yy - 14) * 0.015625'f32
          var fc = if not (f <= 0.0'f32): f else: 0.0'f32
          if 1.0'f32 < f: fc = 1.0'f32
          v = (1.0'f32 - fc) * v - fc * 3000.0'f32
        elif yy < 8:
          let k = float32(8 - yy)
          v = (1.0'f32 - k * f32(0x3e124925'u32)) * v - k * f32(0x40892493'u32)
        outp[i] = v
      let i = col + 32
      var lo = minRegion[i] * 0.001953125'f32
      let t = mainRegion[i] * 0.05000000074505806'f32 + 0.5'f32
      if 0.0'f32 <= t:
        if not (t > 1.0'f32):
          lo = lo + (maxRegion[i] - minRegion[i]) * 0.001953125'f32 * t
        else:
          lo = maxRegion[i] * 0.001953125'f32
      outp[i] = (base + lo) * 0.71875'f32 + -843.75'f32

proc getIslandHeightValue(self: TheEndRandomLevelSource, chunkX: int32, chunkZ: int32, x: int32, z: int32): float32 {.impl: "theendrandomlevelsource_getIslandHeightValue".} =
  let fx = float32(x + chunkX * 2)
  let fz = float32(z + chunkZ * 2)
  let first = sqrt(fz * fz + fx * fx) * -8.0'f32 + 100.0'f32
  result = maxss(first, -100.0'f32)
  if 80.0'f32 < first:
    result = 80.0'f32
  for dx in -12'i32 .. 12'i32:
    let cx = dx + chunkX
    let fdx = float32(x - dx * 2)
    for dz in -12'i32 .. 12'i32:
      let cz = chunkZ + dz
      if int64(cx) * int64(cx) + int64(cz) * int64(cz) > 4096:
        let n = self.islandNoise[].getValue(Vec2(x: float32(cx), y: float32(cz)))
        if not (n >= f32(0xbf666666'u32)):
          let m = (abs(int64(cx)) * 3439 + abs(int64(cz)) * 147) mod 13 + 9
          let fdz = float32(z - dz * 2)
          var v = 100.0'f32 - sqrt(fdz * fdz + fdx * fdx) * float32(m)
          let high = 80.0'f32 < v
          v = maxss(v, -100.0'f32)
          if high:
            v = 80.0'f32
          if result <= v:
            result = v

proc postProcess(self: TheEndRandomLevelSource, neighborhood: ChunkViewSource): bool {.impl: "theendrandomlevelsource_postProcess".} =
  let area = neighborhood.getArea()
  let pos = ChunkPos(x: area.bounds.min.x + 1, z: area.bounds.min.z + 1)
  let chunk = neighborhood.getExistingChunk(pos)
  var owns = PostprocessingManager.instance.tryLock(chunk.getPosition())
  if owns.toBool():
    result = self.postProcessLocked(neighborhood, chunk)
  owns.destruct()

proc postProcessMobsAt(self: TheEndRandomLevelSource, region: BlockSource, x: int32, z: int32, random: var Random) {.impl: "theendrandomlevelsource_postProcessMobsAt".} =
  let spikes = TheEndBiomeDecorator.getSpikesForLevel(region.getLevel2())
  for i in 0 ..< spikes.len:
    if spikes[i].startsInChunk(BlockPos(x: x, y: 0, z: z)):
      let feature = newSpikeFeature(unsafeAddr spikes[i])
      feature.postProcessMobsAt(region, BlockPos(x: spikes[i].getCenterX(), y: 0x2d, z: spikes[i].getCenterZ()), random)
  self.endCityFeature.postProcessMobsAt(region, x, z, random)

proc getMobsAt(self: TheEndRandomLevelSource, region: BlockSource, kind: EntityType, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "theendrandomlevelsource_getMobsAt".} =
  region.getBiome(pos).getMobs(kind)

proc getFeatureTypeAt(self: TheEndRandomLevelSource, pos: BlockPos): StructureFeatureType {.impl: "theendrandomlevelsource_getFeatureTypeAt".} =
  if self.endCityFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(1)
  StructureFeatureType(0)

proc isIslandChunk(self: TheEndRandomLevelSource, x: int32, z: int32): bool {.impl: "theendrandomlevelsource_isIslandChunk".} =
  if int64(z) * int64(z) + int64(x) * int64(x) <= 4096:
    return false
  0.0'f32 <= self.getIslandHeightValue(x, z, 1, 1)

proc gatherStats(self: TheEndRandomLevelSource): string {.impl: "theendrandomlevelsource_gatherStats".} =
  "TheEndRandomLevelSource"

proc findNearestFeature(self: TheEndRandomLevelSource, feature: StructureFeatureType, region: BlockSource, pos: BlockPos, output: var BlockPos): bool {.impl: "theendrandomlevelsource_findNearestFeature".} =
  if int32(feature) == 1:
    return EndCityFeature_getNearestGeneratedFeature(self.endCityFeature, region, pos, output)
  false

proc getStructureTag(self: TheEndRandomLevelSource): CompoundTag {.impl: "theendrandomlevelsource_getStructureTag".} =
  result = newCompoundTag()
  result.putCompound("endcity", self.endCityFeature.getStructureTag())

proc readStructureTag(self: TheEndRandomLevelSource, tag: CompoundTag) {.impl: "theendrandomlevelsource_readStructureTag".} =
  let t = tag.getCompound("endcity")
  if t != nil:
    self.endCityFeature.readStructureTag(t, self.getLevel())

proc destruct(self: TheEndRandomLevelSource) {.impl: "theendrandomlevelsource_destruct".} =
  discard
