import api, structurestypes

proc construct(self: StrongholdFeature, villages: VillageFeature) {.impl: "strongholdfeature_construct".} =
  construct(LargeFeature(self))
  self.positionsGenerated = false
  self.villageFeature = villages
  self.mutex = 0
  self.strongholdCount = 3
  self.gridSize = 200
  self.ringSpread = 150
  self.minDistance = 10
  self.unk5c = 0.25'f32
  self.unk60 = 100

proc isFeatureChunk(self: StrongholdFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "strongholdfeature_isFeatureChunk".} =
  threadMutexLock(addr self.mutex)
  if not self.positionsGenerated:
    self.generatePositions(random, biomeSource)
  var pregenerated = false
  for i in 0 ..< 3:
    if self.strongholdPos[i].x == chunkPos.x and self.strongholdPos[i].z == chunkPos.z:
      pregenerated = true
  threadMutexUnlock(addr self.mutex)
  if pregenerated:
    return true
  if cast[uint32](self.minDistance *% self.minDistance) <= cast[uint32](chunkPos.z *% chunkPos.z +% chunkPos.x *% chunkPos.x):
    let res = self.generateStronghold(biomeSource, self.getCenterOfGrid(chunkPos))
    if res.found and res.pos.x == chunkPos.x and res.pos.z == chunkPos.z:
      return true
  false

proc generatePositions(self: StrongholdFeature, random: var Random, biomeSource: BiomeSource) {.impl: "strongholdfeature_generatePositions".} =
  random.setSeed(biomeSource.seed)
  let pi = Math.PI
  let first = random.nextFloat()
  var angle = (first + first) * pi
  var distance = cast[int32]((random.genrand_int32() and 0xf) + 0x28)
  let scale = Math.mSinScale
  var count = 0'i32
  while true:
    let scaled = scale * angle
    let sinIndex = ftoi(scaled)
    let cosIndex = ftoi(scaled + 16384'f32)
    let fd = float32(distance)
    let fx = Math.mSin[int(cosIndex and 0xffff)] * fd
    let tx = ftoi(fx)
    let baseX = tx -% (if float32(tx) > fx: 1'i32 else: 0'i32)
    let fz = fd * Math.mSin[int(sinIndex and 0xffff)]
    let tz = ftoi(fz)
    let baseZ = tz -% (if float32(tz) > fz: 1'i32 else: 0'i32)
    var found = false
    var x = baseX -% 8
    block search:
      while true:
        var z = baseZ -% 9
        while true:
          z = z +% 1
          let pos = ChunkPos(x: x, z: z)
          if self.villageFeature.isFeatureChunk(biomeSource, random, pos):
            self.strongholdPos[count] = pos
            count = count +% 1
            found = true
            break search
          if not (z < baseZ +% 7):
            break
        let last = x
        x = x +% 1
        if not (last < baseX +% 7):
          break
    if found:
      distance = distance +% 8
      angle = angle + 0.6'f32 * pi
    else:
      distance = distance +% 4
      angle = angle + 0.25'f32 * pi
    if count >= 3:
      break
  self.positionsGenerated = true

proc hasAdditionalStronghold(self: StrongholdFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "strongholdfeature_hasAdditionalStronghold".} =
  if cast[uint32](chunkPos.z *% chunkPos.z +% chunkPos.x *% chunkPos.x) < cast[uint32](self.minDistance *% self.minDistance):
    return false
  let res = self.generateStronghold(biomeSource, self.getCenterOfGrid(chunkPos))
  res.found and res.pos.x == chunkPos.x and res.pos.z == chunkPos.z

proc getNearestGeneratedFeature(self: StrongholdFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "strongholdfeature_getNearestGeneratedFeature".} =
  if not self.positionsGenerated:
    self.generatePositions(region.getLevel2().getRandom(), localBiomeSource(region.getDimension2()))
    self.positionsGenerated = true
  self.getNearestStronghold(region, origin, outPos)

proc getNearestStronghold(self: StrongholdFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "strongholdfeature_getNearestStronghold".} =
  var cp: ChunkPos
  construct(cp, origin)
  let inv = 1.0'f32 / float32(self.gridSize)
  let fx = float32(cp.x) * inv
  let tx = ftoi(fx)
  let cellX = tx -% (if fx < float32(tx): 1'i32 else: 0'i32)
  let fz = float32(cp.z) * inv
  let tz = ftoi(fz)
  let cellZ = tz -% (if fz < float32(tz): 1'i32 else: 0'i32)
  var results = newSeq[StrongholdFeatureStrongholdResult](9)
  var index = 0
  var wanted = 1'u32
  var ring = 1'i32
  while ring < self.unk60:
    var gx = cellX -% ring
    while true:
      var gz = cellZ -% ring
      while true:
        let dx = abs(cellX -% gx)
        let dz = abs(cellZ -% gz)
        if ring < 2 or dx >= ring or dz >= ring:

          wanted = wanted + cast[uint32](ring *% 8)
          if uint32(results.len) < wanted:
            results.setLen(int(wanted))
          var pregenerated = ChunkPos(x: 0, z: 0)
          if self.isPregeneratedStrongholdHere(GridPos(x: gx, z: gz), pregenerated):
            results[index] = StrongholdFeatureStrongholdResult(found: true, pos: pregenerated)
          else:
            let size = self.gridSize
            let center = ChunkPos(x: size *% gx +% size div 2, z: size *% gz +% size div 2)
            results[index] = self.generateStronghold(localBiomeSource(region.getDimension2()), center)
          inc index
        let last = gz
        gz = gz +% 1
        if not (last < cellZ +% ring):
          break
      let last = gx
      gx = gx +% 1
      if not (last < cellX +% ring):
        break
    var any = false
    for r in results:
      if r.found:
        any = true
        break
    if any:
      var closest = 0
      var best = 0x7fffffff'i32
      for i in 0 ..< results.len:
        if results[i].found:
          let dist = (results[i].pos.z -% cp.z) *% (results[i].pos.z -% cp.z) +% (results[i].pos.x -% cp.x) *% (results[i].pos.x -% cp.x)
          if dist < best:
            closest = i
          if dist <= best:
            best = dist
      outPos = initBlockPos(results[closest].pos, 0x20)
      return true
    ring = ring +% 1
  false

proc createStructureStart(self: StrongholdFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "strongholdfeature_createStructureStart".} =
  newStrongholdStart(dimension, random, chunkPos.x, chunkPos.z)

proc getGuesstimatedFeaturePositions(self: StrongholdFeature): seq[BlockPos] {.impl: "strongholdfeature_getGuesstimatedFeaturePositions".} =
  result = @[]
  for i in 0 ..< 3:
    result.add(self.strongholdPos[i].getMiddleBlockPosition(0x40))

proc isBeyondMinimumDistance(self: StrongholdFeature, chunkPos: ChunkPos): bool {.impl: "strongholdfeature_isBeyondMinimumDistance".} =
  cast[uint32](self.minDistance *% self.minDistance) <= cast[uint32](chunkPos.z *% chunkPos.z +% chunkPos.x *% chunkPos.x)

proc floorDiv32(v: int32, inv: float32): int32 =
  let f = float32(v) * inv
  let i = ftoi(f)
  i -% (if f < float32(i): 1'i32 else: 0'i32)

proc generateStronghold(self: StrongholdFeature, biomeSource: BiomeSource, chunkPos: ChunkPos): StrongholdFeatureStrongholdResult {.impl: "strongholdfeature_generateStronghold".} =
  if cast[uint32](chunkPos.z *% chunkPos.z +% chunkPos.x *% chunkPos.x) < cast[uint32](self.minDistance *% self.minDistance):
    return
  let inv = 1.0'f32 / float32(self.gridSize)
  let cellX = floorDiv32(chunkPos.x, inv)
  let cellZ = floorDiv32(chunkPos.z, inv)
  var rng = initRandom()
  rng.setSeed(biomeSource.seed + 0x5d534e7'u32 + cast[uint32](chunkPos.z) * 0xbe68aeb9'u32 + cast[uint32](chunkPos.x) * 0x9babeb51'u32)
  let margin = self.gridSize -% self.ringSpread
  let minX = margin +% cellX *% self.gridSize
  let minZ = margin +% cellZ *% self.gridSize
  let span = cast[uint32](self.ringSpread -% margin)
  var dx = 0'u32
  if self.ringSpread != margin:
    dx = rng.genrand_int32() mod span
  var dz = 0'u32
  if span != 0:
    dz = rng.genrand_int32() mod span
  result.pos = ChunkPos(x: cast[int32](dx) +% minX, z: cast[int32](dz) +% minZ)
  if not (rng.nextFloat() >= self.unk5c):
    result.found = true
proc getCenterOfGrid(self: StrongholdFeature, chunkPos: ChunkPos): ChunkPos {.impl: "strongholdfeature_getCenterOfGrid".} =
  let size = self.gridSize
  let inv = 1.0'f32 / float32(size)
  ChunkPos(x: floorDiv32(chunkPos.x, inv) *% size +% size div 2, z: floorDiv32(chunkPos.z, inv) *% size +% size div 2)

proc getGridCoordinates(self: StrongholdFeature, chunkPos: ChunkPos): GridPos {.impl: "strongholdfeature_getGridCoordinates".} =
  let inv = 1.0'f32 / float32(self.gridSize)
  GridPos(x: floorDiv32(chunkPos.x, inv), z: floorDiv32(chunkPos.z, inv))

proc isPregeneratedStrongholdHere(self: StrongholdFeature, grid: GridPos, outPos: var ChunkPos): bool {.impl: "strongholdfeature_isPregeneratedStrongholdHere".} =
  threadMutexLock(addr self.mutex)
  defer: threadMutexUnlock(addr self.mutex)
  var i = 0'i32
  while i < self.strongholdCount:
    let p = self.strongholdPos[i]
    let inv = 1.0'f32 / float32(self.gridSize)
    if floorDiv32(p.x, inv) == grid.x:
      let inv2 = 1.0'f32 / float32(self.gridSize)
      if floorDiv32(p.z, inv2) == grid.z:
        outPos = p
        return true
    inc i
  false

proc hasStrongholds(self: StrongholdFeature, results: seq[StrongholdFeatureStrongholdResult]): bool {.impl: "strongholdfeature_hasStrongholds".} =
  for r in results:
    if r.found:
      return true
  false

proc closestChunkPos(self: StrongholdFeature, chunkPos: ChunkPos, results: var seq[StrongholdFeatureStrongholdResult]): ptr ChunkPos {.impl: "strongholdfeature_closestChunkPos".} =
  var index = 0
  var best = 0x7fffffff'i32
  for i in 0 ..< results.len:
    if results[i].found:
      let dist = (results[i].pos.z -% chunkPos.z) *% (results[i].pos.z -% chunkPos.z) +% (results[i].pos.x -% chunkPos.x) *% (results[i].pos.x -% chunkPos.x)
      if dist < best:
        index = i
      if dist <= best:
        best = dist
  if results.len == 0:
    return nil
  addr results[index].pos

proc sameGrid(self: StrongholdFeature, a: GridPos, b: GridPos): bool {.impl: "strongholdfeature_sameGrid".} =
  a.x == b.x and a.z == b.z

proc logStrongholdData(self: StrongholdFeature, results: seq[StrongholdFeatureStrongholdResult]) {.impl: "strongholdfeature_logStrongholdData".} =
  discard

proc destruct(self: StrongholdFeature) {.impl: "strongholdfeature_destruct".} =
  StructureFeature_destruct(self)

proc getFeatureName(self: StrongholdFeature): string {.impl: "strongholdfeature_getFeatureName".} =
  "Stronghold"
