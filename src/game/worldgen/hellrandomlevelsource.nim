import gamemath
import api
import game/worldgen/worldgentypes

proc f32(bits: uint32): float32 {.inline.} = cast[float32](bits)

proc getLocal(self: HellRandomLevelSource): ref HellRandomLevelSourceLocal =
  self.threadData.getLocal()

proc newNoise(random: var Random, levels: int32): ref PerlinNoise =
  new result
  construct(result[], random, levels, 0)

proc construct(self: HellRandomLevelSource, dimension: Dimension, seed: uint32) {.impl: "hellrandomlevelsource_construct".} =
  construct(ChunkSource(self), dimension, 16)
  construct(self.threadData, proc (): ref HellRandomLevelSourceLocal {.closure, raises: [].} =
    new(result))
  self.netherBridgeFeature = newNetherBridgeFeature()
  var random: Random
  random.setSeed(seed)
  self.lperlinNoise1 = newNoise(random, 16)
  self.lperlinNoise2 = newNoise(random, 16)
  self.perlinNoise1 = newNoise(random, 8)
  self.perlinNoise2 = newNoise(random, 4)
  self.perlinNoise3 = newNoise(random, 4)
  self.scaleNoise = newNoise(random, 10)
  self.depthNoise = newNoise(random, 16)

proc prepareHeights(self: HellRandomLevelSource, volume: var BlockVolume, x: int32, z: int32) {.impl: "hellrandomlevelsource_prepareHeights".} =
  var heights: array[425, float32]
  self.getHeights(addr heights[0], x shl 2, 0, z shl 2)
  let height = cast[uint32](volume.height)
  let shift = uint32(cast[uint8](ftoi(ln(float32(float64(height))) * 1.4426950216293335'f32)))
  let stride = 1'u32 shl (shift and 0x1f)
  let arr = volBlocks(volume)
  let rock = Block.mNetherrack.blockId.value
  let lava = Block.mStillLava.blockId.value
  template put(idx: uint32, v: float32, yy: uint32) =
    var id = 0'u8
    if yy < cast[uint32](int32(self.getDimension().seaLevel)):
      id = lava
    if 0.0'f32 < v:
      id = rock
    arr[idx] = id
  if not (7 < height):
    return
  for cx in 0'i32 ..< 4:
    for cz in 0'i32 ..< 4:
      let c00 = (cz + cx * 5) * 17
      let c01 = (cz + 1 + cx * 5) * 17
      let c10 = (cz + cx * 5 + 5) * 17
      let c11 = (cz + 1 + cx * 5 + 5) * 17
      var cy = 0'u32
      while true:
        var v00 = heights[c00 + int32(cy)]
        var v01 = heights[c01 + int32(cy)]
        var v10 = heights[c10 + int32(cy)]
        var v11 = heights[c11 + int32(cy)]
        let d01 = (heights[c01 + int32(cy) + 1] - v01) * 0.125'f32
        let d00 = (heights[c00 + int32(cy) + 1] - v00) * 0.125'f32
        let d11 = (heights[c11 + int32(cy) + 1] - v11) * 0.125'f32
        let d10 = (heights[c10 + int32(cy) + 1] - v10) * 0.125'f32
        for sy in 0'u32 ..< 8:
          let yy = sy + cy * 8
          let stepB = (v11 - v01) * 0.25'f32
          let stepA = (v10 - v00) * 0.25'f32
          var a = v00
          var b = v01
          for sx in 0'i32 ..< 4:
            var idx = (cast[uint32](cx * 4 + sx) shl ((shift + 4) and 0x1f)) or yy or
              (cast[uint32](cz shl 2) shl (shift and 0x1f))
            let zStep = (b - a) * 0.25'f32
            var v = a
            put(idx, v, yy)
            idx += stride
            v = v + zStep
            put(idx, v, yy)
            idx += stride
            v = v + zStep
            put(idx, v, yy)
            idx += stride
            v = v + zStep
            put(idx, v, yy)
            b = b + stepB
            a = a + stepA
          v01 = v01 + d01
          v00 = v00 + d00
          v11 = v11 + d11
          v10 = v10 + d10
        cy = cy + 1
        if not (cy < (height shr 3)): break

proc getHeights(self: HellRandomLevelSource, buffer: ptr float32, x: int32, y: int32, z: int32) {.impl: "hellrandomlevelsource_getHeights".} =
  let outp = cast[ptr UncheckedArray[float32]](buffer)
  let origin = Vec3(x: float32(x), y: float32(y), z: float32(z))
  var scaleRegion, depthRegion: array[85, float32]
  var mainRegion, minRegion, maxRegion: array[425, float32]

  self.scaleNoise[].getRegion(addr scaleRegion[0], origin, 5, 1, 5, Vec3(x: 1.0'f32, y: 0.0'f32, z: 1.0'f32))
  self.depthNoise[].getRegion(addr depthRegion[0], origin, 5, 1, 5, Vec3(x: 100.0'f32, y: 0.0'f32, z: 100.0'f32))
  self.perlinNoise1[].getRegion(addr mainRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x4108e1e5'u32), y: f32(0x4208e1e4'u32), z: f32(0x4108e1e5'u32)))
  self.lperlinNoise1[].getRegion(addr minRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x442b1a5e'u32), y: f32(0x450053c6'u32), z: f32(0x442b1a5e'u32)))
  self.lperlinNoise2[].getRegion(addr maxRegion[0], origin, 5, 17, 5,
    Vec3(x: f32(0x442b1a5e'u32), y: f32(0x450053c6'u32), z: f32(0x442b1a5e'u32)))
  let pi = Math.PI
  let scale = Math.mSinScale
  var yoffs: array[17, float32]
  for i in 0'i32 ..< 16:
    let fy = float32(i)
    let c = Math.mSin[int(cast[uint32](ftoi(fy * f32(0x3eb4b4b5'u32) * pi * scale + 16384.0'f32)) and 0xffff'u32)]
    var v = c + c
    let yy = if i > 8: 16.0'f32 - fy else: fy
    let d = 4.0'f32 - yy
    if yy < 4.0'f32:
      v = v - d * d * 10.0'f32 * d
    yoffs[i] = v
  block:
    let c = Math.mSin[int(cast[uint32](ftoi(pi * f32(0x40b4b4b5'u32) * scale + 16384.0'f32)) and 0xffff'u32)]
    yoffs[16] = c + c + -640.0'f32
  for ox in 0'i32 ..< 5:
    for oz in 0'i32 ..< 5:
      let col = (ox * 5 + oz) * 17
      for yy in 0'i32 ..< 16:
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
        v = v - yoffs[yy]
        if yy > 13:
          let kf = float32(yy - 13)
          v = (1.0'f32 - kf * 0.3333333432674408'f32) * v - kf * 3.3333334922790527'f32
        outp[i] = v
      outp[col + 16] = -10.0'f32

proc buildSurfaces(self: HellRandomLevelSource, volume: var BlockVolume, pos: ChunkPos) {.impl: "hellrandomlevelsource_buildSurfaces".} =
  let td = self.getLocal()
  let h = volume.height
  let origin = initVec3(initBlockPos(pos, 0))
  let fx = origin.x * 16.0'f32
  let fz = 16.0'f32 * origin.z
  var sandRegion, gravelRegion, depthRegion: array[256, float32]
  self.perlinNoise2[].getRegion(addr sandRegion[0], Vec3(x: fx, y: fz, z: 0.0'f32), 16, 16, 1,
    Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
  self.perlinNoise2[].getRegion(addr gravelRegion[0], Vec3(x: fx, y: 109.0'f32, z: fz), 16, 1, 16,
    Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
  self.perlinNoise3[].getRegion(addr depthRegion[0], Vec3(x: fx, y: fz, z: 0.0'f32), 16, 16, 1,
    Vec3(x: 2.0'f32, y: 2.0'f32, z: 2.0'f32))
  let arr = volBlocks(volume)
  let rock = Block.mNetherrack.blockId.value
  for x in 0'i32 ..< 16:
    for z in 0'i32 ..< 16:
      let i = int(z * 16 + x)
      let sandV = td.random.nextFloat() * 0.20000000298023224'f32 + sandRegion[i]
      let gravelV = td.random.nextFloat() * 0.20000000298023224'f32 + gravelRegion[i]
      let r3 = td.random.nextFloat()
      var y = volume.height - 1
      if not (-1 < y):
        continue
      let runDepth = ftoi(r3 * 0.25'f32 + (depthRegion[i] * 0.3333333432674408'f32 + 3.0'f32))
      var filler = rock
      var top = rock
      var run = -1'i32
      let col = (int(volume.depth) * int(x) + int(z)) * int(volume.height)
      while y >= 0:
        let ra = td.random.genrand_int32()
        let rb = td.random.genrand_int32()
        if not (cast[uint32](y) < cast[uint32](volume.height - 1) - ra mod 5 and cast[int32](rb mod 5) < y):
          arr[col + int(y)] = Block.mBedrock.blockId.value
        else:
          let b = arr[col + int(y)]
          if b == 0:
            run = -1
          elif b == rock:
            if run == -1:
              if runDepth < 1:
                top = 0
                filler = b
              elif y < h - 0x44:
                discard
              elif y <= h - 0x3f:
                top = b
                if 0.0'f32 < gravelV:
                  top = Block.mGravel.blockId.value
                filler = b
                if 0.0'f32 < sandV:
                  top = Block.mSoulSand.blockId.value
                  filler = top
              if y < h - 0x40:
                if top == 0 or Block.mBlocks[top].getMaterial().isType(MaterialType(0)):
                  top = Block.mStillLava.blockId.value
              arr[col + int(y)] = if h - 0x41 <= y: top else: filler
              run = runDepth
            elif run > 0:
              arr[col + int(y)] = filler
              run = run - 1
        y = y - 1

proc requestChunk(self: HellRandomLevelSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "hellrandomlevelsource_requestChunk".} =
  if int32(mode) != 0:
    return newLevelChunk(self.dimension, pos, false)
  nil

proc loadChunk(self: HellRandomLevelSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "hellrandomlevelsource_loadChunk".} =
  let pos = chunk.getPosition()
  let td = self.getLocal()
  td.random.setSeed(cast[uint32](pos.z) * 0xf1565bd5'u32 + cast[uint32](pos.x) * 0x9939f508'u32)
  zeroMem(addr td.blocks[0], 0x8000)
  zeroMem(addr td.data[0], 0x4000)
  var vol = initBlockVolume(addr td.blocks[0], 0x8000, addr td.data[0], 0x4000, 16, 128, 16)
  let biomeSource = self.getDimension().getBiomes().getLocal()
  biomeSource.fillBiomeData(chunk, chunk.getMin().x, chunk.getMin().z)
  self.prepareHeights(vol, pos.x, pos.z)
  self.buildSurfaces(vol, pos)
  td.caveFeature.apply(vol, chunk, self.getDimension(), td.random)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), 0x80)
  chunk.recomputeHeightMap(false)
  if chunk.getGenerator() == nil:
    chunk.setGenerator(self)
  discard chunk.changeState(ChunkState(1), ChunkState(2))

proc postProcessLocked(self: HellRandomLevelSource, view: ChunkViewSource, chunk: LevelChunk): bool =
  let cpos = chunk.getPosition()
  let region = newBlockSource(ChunkSource(view).getLevel(), ChunkSource(view).getDimension(), view, false, true)
  var tickQueue: BlockTickingQueue
  construct(tickQueue.random)
  region.setTickingQueue(tickQueue)
  let td = self.getLocal()
  self.netherBridgeFeature.apply(chunk, self.getDimension(), td.random)
  let x16 = cast[uint32](cpos.x shl 4)
  let z16 = cast[uint32](cpos.z shl 4)
  td.random.setSeed(self.level.getSeed())
  let a = td.random.genrand_int32() shr 1 or 1
  let b = td.random.genrand_int32() shr 1 or 1
  td.random.setSeed((cast[uint32](cpos.z) * b + cast[uint32](cpos.x) * a) xor self.level.getSeed())
  let changed = self.netherBridgeFeature.postProcess(region, td.random, cpos.x, cpos.z)
  let lava = Block.mFlowingLava.blockId
  let x8 = x16 or 8
  let z8 = z16 or 8
  template spot(xb, zb: uint32, yexpr: untyped): BlockPos =
    block:
      let ra {.inject.} = td.random.genrand_int32()
      let rb {.inject.} = td.random.genrand_int32()
      let rc {.inject.} = td.random.genrand_int32()
      BlockPos(x: cast[int32]((ra and 0xf) + xb), y: cast[int32](yexpr), z: cast[int32]((rc and 0xf) + zb))
  let spring = newHellSpringFeature(lava, false)
  for i in 0 ..< 8:
    let p = spot(x8, z8, rb mod 0x78 + 4)
    discard HellSpringFeature_place(spring, region, p, td.random)
    tickQueue.add(region, p, lava, 0, 0)
  let fire = HellFireFeature()
  construct(Feature(fire), nil)
  block:
    let r1 = td.random.genrand_int32()
    let r2 = td.random.genrand_int32()
    let n = cast[int32](r2 mod (r1 mod 10 + 1))
    var i = -1'i32
    while true:
      let p = spot(x8, z8, rb mod 0x78 + 4)
      discard HellFireFeature_place(fire, region, p, td.random)
      i = i + 1
      if not (i < n): break
  let glow = GlowStoneFeature()
  construct(Feature(glow), nil)
  block:
    let r1 = td.random.genrand_int32()
    let r2 = td.random.genrand_int32()
    let n = cast[int32](r2 mod (r1 mod 10 + 1))
    for i in 0'i32 ..< n:
      let p = spot(x8, z8, rb mod 0x78 + 4)
      discard GlowStoneFeature_place(glow, region, p, td.random)
  for i in 0 ..< 10:
    let p = spot(x8, z8, rb and 0x7f)
    discard GlowStoneFeature_place(glow, region, p, td.random)
  let brown = newFlowerFeature(Block.mBrownMushroom.blockId)
  discard td.random.genrand_int32()
  block:
    let p = spot(x8, z8, rb and 0x7f)
    discard FlowerFeature_place(brown, region, p, td.random)
  let red = newFlowerFeature(Block.mRedMushroom.blockId)
  discard td.random.genrand_int32()
  block:
    let p = spot(x8, z8, rb and 0x7f)
    discard FlowerFeature_place(red, region, p, td.random)
  let quartz = newOreFeature(Block.mQuartzOre.blockId, 0xe)
  for i in 0 ..< 0x10:
    let p = spot(x16, z16, rb mod 0x6c + 10)
    discard OreFeature_place(quartz, region, p, td.random)
  let rockSpring = newHellSpringFeature(lava, true)
  for i in 0 ..< 0x10:
    let p = spot(x16, z16, rb mod 0x6c + 10)
    discard HellSpringFeature_place(rockSpring, region, p, td.random)
    tickQueue.add(region, p, lava, 0, 0)
  let magma = newOreFeature(Block.mMagmaBlock.blockId, 0x1c)
  for i in 0 ..< 9:
    let p = spot(x16, z16, rb mod 0xe + 0x17)
    discard OreFeature_place(magma, region, p, td.random)
  tickQueue.tickAllPendingTicks(region)
  if changed:
    chunk.setUnsaved()
  region.destruct()
  true

proc postProcess(self: HellRandomLevelSource, view: ChunkViewSource): bool {.impl: "hellrandomlevelsource_postProcess".} =
  let area = view.getArea()
  let pos = ChunkPos(x: area.bounds.min.x + 1, z: area.bounds.min.z + 1)
  let chunk = view.getExistingChunk(pos)
  var owns = PostprocessingManager.instance.tryLock(chunk.getPosition())
  if owns.toBool():
    result = self.postProcessLocked(view, chunk)
  owns.destruct()

proc getMobsAt(self: HellRandomLevelSource, region: BlockSource, kind: EntityType, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "hellrandomlevelsource_getMobsAt".} =
  result = addr Biome.EMPTY_MOBLIST2
  if EntityClassTree.isTypeInstanceOf(kind, EntityType(0xb00)):
    if self.netherBridgeFeature.isInsideFeature(pos.x, pos.y, pos.z):
      return self.netherBridgeFeature.getBridgeEnemies()
    if self.netherBridgeFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
      if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mNetherBrick.blockId.value:
        result = self.netherBridgeFeature.getBridgeEnemies()

proc getFeatureTypeAt(self: HellRandomLevelSource, pos: BlockPos): StructureFeatureType {.impl: "hellrandomlevelsource_getFeatureTypeAt".} =
  if self.netherBridgeFeature.isInsideBoundingFeature(pos.x, pos.y, pos.z):
    return StructureFeatureType(2)
  StructureFeatureType(0)

proc gatherStats(self: HellRandomLevelSource): string {.impl: "hellrandomlevelsource_gatherStats".} =
  "HellRandomLevelSource"

proc findNearestFeature(self: HellRandomLevelSource, kind: StructureFeatureType, region: BlockSource, origin: BlockPos, pos: var BlockPos): bool {.impl: "hellrandomlevelsource_findNearestFeature".} =
  if int32(kind) == 2:
    return self.netherBridgeFeature.getNearestGeneratedFeature(region, origin, pos)
  false

proc getStructureTag(self: HellRandomLevelSource): CompoundTag {.impl: "hellrandomlevelsource_getStructureTag".} =
  result = newCompoundTag()
  result.putCompound("bridge", self.netherBridgeFeature.getStructureTag())

proc readStructureTag(self: HellRandomLevelSource, tag: CompoundTag) {.impl: "hellrandomlevelsource_readStructureTag".} =
  let t = tag.getCompound("bridge")
  if t != nil:
    self.netherBridgeFeature.readStructureTag(t, self.getLevel())

proc destruct(self: HellRandomLevelSource) {.impl: "hellrandomlevelsource_destruct".} =
  discard
