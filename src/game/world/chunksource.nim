import gamemath
import api
import worldcorehelpers

const neighborhood: array[9, ChunkPos] = [ChunkPos(x: -1, z: -1), ChunkPos(x: 0, z: -1), ChunkPos(x: 1, z: -1),
  ChunkPos(x: -1, z: 0), ChunkPos(x: 0, z: 0), ChunkPos(x: 1, z: 0), ChunkPos(x: -1, z: 1), ChunkPos(x: 0, z: 1),
  ChunkPos(x: 1, z: 1)]

const featureNames = ["endcity", "fortress", "mineshaft", "monument", "stronghold", "temple", "village", "mansion"]

proc getView(self: ChunkSource, min: BlockPos, max: BlockPos, mode: ChunkSourceLoadMode, circle: bool, add: proc (a0: var LevelChunk) {.closure, raises: [].}): ChunkGridArea {.impl: "chunksource_getView".} =
  let source {.cursor.} = self
  gridInit(result, BlockPos(x: min.x, y: 0, z: min.z), BlockPos(x: max.x, y: 0, z: max.z), 0x10,
    proc (pos: Pos): LevelChunk {.closure, raises: [].} =
      source.getOrLoadChunk(ChunkPos(x: pos.x, z: pos.z), mode),
    proc (chunk: var LevelChunk) {.closure, raises: [].} =
      discard source.releaseChunk(chunk),
    circle, add)

proc getView(self: ChunkSource, center: BlockPos, radius: int32, mode: ChunkSourceLoadMode, circle: bool, add: proc (a0: var LevelChunk) {.closure, raises: [].}): ChunkGridArea {.impl: "chunksource_getViewV2".} =
  self.getView(BlockPos(x: center.x - radius, y: center.y - radius, z: center.z - radius),
    BlockPos(x: center.x + radius, y: center.y + radius, z: center.z + radius), mode, circle, add)

proc getChunkPriority(self: ChunkSource, chunk: LevelChunk): int32 {.impl: "chunksource_getChunkPriority".} =
  if self.level.isNil:
    return 0
  var best = 3.4028235e38'f32
  var origin = v3(chunk.getMin())
  origin.y = 0
  self.dimension.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    let p = player.getPos()
    let dx = p.x - origin.x
    let dz = p.z - origin.z

    let d = (dz * dz + dx * dx) + origin.y * origin.y
    if not (d >= best):
      best = d
    true)
  if zfEq(best, 3.4028235e38'f32):
    best = 0
  ftoi(sqrt(best)) +% 1000

proc getDimension(self: ChunkSource): Dimension {.impl: "chunksource_getDimension".} =
  self.dimension

proc fireChunkLoaded(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_fireChunkLoaded".} =
  if not self.level.isNil:
    self.level.onChunkLoaded(chunk)

proc getOrLoadChunk(self: ChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "chunksource_getOrLoadChunk".} =
  let chunk = self.requestChunk(pos, mode)
  if self.level.isNil:
    if chunk.isNil:
      return nil
  else:
    if self.level.isClientSide():
      return chunk
    let tearingDown = self.level.getTearingDown()
    if chunk.isNil:
      return nil
    if tearingDown:
      return chunk
  if int32(mode) == 1 and (int32(chunk.getState()) and 0xff) == 0:
    discard self.requestChunk(pos, ChunkSourceLoadMode(0))
    let done = new bool
    let source {.cursor.} = self
    let rawChunk {.cursor.} = chunk
    self.dimension.taskGroup.queue(
      proc (): bool {.closure, raises: [].} =
        if rawChunk.tryChangeState(ChunkState(0), ChunkState(1)):
          source.loadChunk(rawChunk, false)
          done[] = true
        true,
      proc () {.closure, raises: [].} =
        if not source.releaseChunk(rawChunk) and done[]:
          source.checkForUnblockedChunksForPostProcessing(rawChunk),
      self.getChunkPriority(chunk) + 0x20, 0x30)
  chunk

proc checkForUnblockedChunksForPostProcessing(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_checkForUnblockedChunksForPostProcessing".} =
  for off in neighborhood:
    let p = chunk.getPosition()
    let near = self.getExistingChunk(ChunkPos(x: off.x + p.x, z: off.z + p.z))
    if not near.isNil:
      let state = int32(near.getState()) and 0xff
      if 1 < state:
        if state == 2:
          self.checkChunkFreeToPostProcess(near)
        elif state == 4:
          self.checkForReplacmentData(near)
        elif state == 6:
          self.relightChunk(near)

proc getGeneratedChunk(self: ChunkSource, pos: ChunkPos): LevelChunk {.impl: "chunksource_getGeneratedChunk".} =
  let chunk = self.getExistingChunk(pos)
  if not chunk.isNil and (int32(chunk.getState()) and 0xff) < 2:
    return nil
  chunk

proc checkChunkFreeToPostProcess(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_checkChunkFreeToPostProcess".} =
  let pos = chunk.getPosition()
  let xOdd = (pos.x and 1) != 0
  let zOdd = (pos.z and 1) != 0

  var side = 2'i32
  var rows = 2'i32
  if xOdd and not zOdd:
    side = 4
  elif not xOdd and zOdd:
    side = 4
    rows = 4
  elif xOdd and zOdd:
    rows = 4
  const order = [(-1'i32, -1'i32), (0'i32, -1'i32), (1'i32, -1'i32), (-1'i32, 0'i32), (1'i32, 0'i32), (-1'i32, 1'i32),
    (0'i32, 1'i32), (1'i32, 1'i32)]
  for (dx, dz) in order:
    let p = chunk.getPosition()
    let near = self.getExistingChunk(ChunkPos(x: p.x + dx, z: p.z + dz))
    if near.isNil:
      return
    let state = int32(near.getState()) and 0xff
    if state < 2:
      return
    if state < (if dz == 0: side else: rows):
      return
  self.startPostProcessing(chunk)

proc neighborView(self: ChunkSource, chunk: LevelChunk, minState: int32): ChunkViewSource =
  let view = newChunkViewSource(self, ChunkSourceLoadMode(0))
  let mn = chunk.getMin()
  let mx = chunk.getMax()
  view.move(BlockPos(x: mn.x - 0x10, y: mn.y - 0x10, z: mn.z - 0x10), BlockPos(x: mx.x + 0x10, y: mx.y + 0x10, z: mx.z + 0x10))
  for c in view.getArea().chunks:
    if c.isNil or (int32(c.getState()) and 0xff) < minState:
      destruct(view)
      return nil
  view

proc checkForReplacmentData(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_checkForReplacmentData".} =
  let chunk {.cursor.} = chunk
  if not self.level.isNil and self.level.getTearingDown():
    return
  let view = self.neighborView(chunk, 4)
  if view.isNil:
    return
  let done = new bool
  let source {.cursor.} = self
  self.dimension.taskGroup.queue(
    proc (): bool {.closure, raises: [].} =
      if chunk.tryChangeState(ChunkState(4), ChunkState(5)):
        var owns = PostprocessingManager.instance.tryLock(chunk.getPosition())
        if owns.toBool():
          chunk.getGenerator().checkAndReplaceChunk(chunk)
          chunk.recomputeHeightMap(true)
          discard chunk.changeState(ChunkState(5), ChunkState(6))
          done[] = true
          destruct(owns)
          return true
        discard chunk.changeState(ChunkState(5), ChunkState(4))
        destruct(owns)
        return false
      true,
    proc () {.closure, raises: [].} =
      if done[]:
        source.checkForUnblockedChunksForPostProcessing(chunk)
      view.clear(),
    self.getChunkPriority(chunk) + 0x60, 0x30)

proc relightChunk(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_relightChunk".} =
  let chunk {.cursor.} = chunk
  if not self.level.isNil and self.level.getTearingDown():
    return
  let view = self.neighborView(chunk, 6)
  if view.isNil:
    return
  let done = new bool
  let source {.cursor.} = self
  self.dimension.taskGroup.queue(
    proc (): bool {.closure, raises: [].} =
      if chunk.tryChangeState(ChunkState(6), ChunkState(7)):
        if chunk.generateOriginalLighting(view):
          discard chunk.changeState(ChunkState(7), ChunkState(8))
          done[] = true
          return true
        discard chunk.changeState(ChunkState(7), ChunkState(6))
        return false
      true,
    proc () {.closure, raises: [].} =
      if done[] and not source.level.isNil:
        source.level.onChunkLoaded(chunk)
      view.clear(),
    self.getChunkPriority(chunk) + 0x80, 0x30)

proc checkNeighborPostProcessed(self: ChunkSource, chunk: LevelChunk, offset: ChunkPos): bool {.impl: "chunksource_checkNeighborPostProcessed".} =
  let p = chunk.getPosition()
  let near = self.getExistingChunk(ChunkPos(x: offset.x + p.x, z: offset.z + p.z))
  if near.isNil or (int32(near.getState()) and 0xff) < 2:
    return false
  3 < (int32(near.getState()) and 0xff)

proc checkNeighborGenerated(self: ChunkSource, chunk: LevelChunk, offset: ChunkPos): bool {.impl: "chunksource_checkNeighborGenerated".} =
  let p = chunk.getPosition()
  let near = self.getExistingChunk(ChunkPos(x: offset.x + p.x, z: offset.z + p.z))
  if near.isNil or (int32(near.getState()) and 0xff) < 2:
    return false
  1 < (int32(near.getState()) and 0xff)

proc startPostProcessing(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_startPostProcessing".} =
  let chunk {.cursor.} = chunk
  if not self.level.isNil and self.level.getTearingDown():
    return
  let view = self.neighborView(chunk, 2)
  if view.isNil:
    return
  let done = new bool
  let source {.cursor.} = self
  self.dimension.taskGroup.queue(
    proc (): bool {.closure, raises: [].} =
      if chunk.tryChangeState(ChunkState(2), ChunkState(3)):
        if chunk.getGenerator().postProcess(view):
          discard chunk.changeState(ChunkState(3), ChunkState(4))
          done[] = true
          return true
        discard chunk.changeState(ChunkState(3), ChunkState(2))
        return false
      true,
    proc () {.closure, raises: [].} =
      if done[]:
        source.checkForUnblockedChunksForPostProcessing(chunk)
      view.clear(),
    self.getChunkPriority(chunk) + 0x40, 0x30)

proc getFeatureName(T: typedesc[ChunkSource], kind: StructureFeatureType): string {.impl: "chunksource_getFeatureName".} =
  if ChunkSource.mFeatureNames.len == 0:
    for i in 0 ..< featureNames.len:
      ChunkSource.mFeatureNames[StructureFeatureType(i + 1)] = featureNames[i]

  ChunkSource.mFeatureNames.getOrDefault(kind, "")

proc getFeatureId(T: typedesc[ChunkSource], name: string): StructureFeatureType {.impl: "chunksource_getFeatureId".} =
  if ChunkSource.mFeatureIds.len == 0:
    for i in 0 ..< featureNames.len:
      ChunkSource.mFeatureIds[featureNames[i]] = StructureFeatureType(i + 1)

  ChunkSource.mFeatureIds.getOrDefault(name, StructureFeatureType(1))
proc construct(self: ChunkSource, dimension: Dimension, side: int32) {.impl: "chunksource_construct".} =
  self.chunkSide = side
  self.level = if dimension != nil: dimension.getLevel() else: nil
  self.dimension = dimension
  self.parent = nil
  self.ownedParent = nil

proc construct(self: ChunkSource, parent: ChunkSource) {.impl: "chunksource_constructV2".} =
  self.chunkSide = parent.chunkSide
  self.level = parent.level
  self.dimension = parent.dimension
  self.parent = parent
  self.ownedParent = nil

proc getChunkSide(self: ChunkSource): int32 {.impl: "chunksource_getChunkSide".} =
  self.chunkSide

proc construct2(self: ChunkSource, parent: ChunkSource) {.impl: "chunksource_construct2".} =
  self.chunkSide = parent.chunkSide
  self.level = parent.level
  self.dimension = parent.dimension
  self.parent = parent
  self.ownedParent = parent

proc destruct(self: ChunkSource) {.impl: "chunksource_destruct".} =
  if self.ownedParent != nil:
    self.ownedParent.destruct()
  self.ownedParent = nil

proc getLevel(self: ChunkSource): Level {.impl: "chunksource_getLevel".} =
  self.level

proc getExistingChunk(self: ChunkSource, pos: ChunkPos): LevelChunk {.impl: "chunksource_getExistingChunk".} =
  nil

proc requestChunk(self: ChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "chunksource_requestChunk".} =
  if self.parent == nil: nil else: self.parent.requestChunk(pos, mode)

proc releaseChunk(self: ChunkSource, chunk: LevelChunk): bool {.impl: "chunksource_releaseChunk".} =
  if self.parent == nil: false else: self.parent.releaseChunk(chunk)

proc postProcess(self: ChunkSource, view: ChunkViewSource): bool {.impl: "chunksource_postProcess".} =
  true

proc checkAndReplaceChunk(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_checkAndReplaceChunk".} =
  discard

proc loadChunk(self: ChunkSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "chunksource_loadChunk".} =
  if self.parent != nil:
    self.parent.loadChunk(chunk, forceImmediateReplacementDataLoad)

proc hintDiscardBatchBegin(self: ChunkSource) {.impl: "chunksource_hintDiscardBatchBegin".} =
  if self.parent != nil:
    self.parent.hintDiscardBatchBegin()

proc hintDiscardBatchEnd(self: ChunkSource) {.impl: "chunksource_hintDiscardBatchEnd".} =
  if self.parent != nil:
    self.parent.hintDiscardBatchEnd()

proc acquireDiscarded(self: ChunkSource, chunk: var LevelChunk) {.impl: "chunksource_acquireDiscarded".} =
  if self.parent != nil:
    self.parent.acquireDiscarded(chunk)

proc flushPendingWrites(self: ChunkSource) {.impl: "chunksource_flushPendingWrites".} =
  if self.parent != nil:
    self.parent.flushPendingWrites()

proc getParent(self: ChunkSource): ChunkSource {.impl: "chunksource_getParent".} =
  self.parent

proc getAvailableChunk(self: ChunkSource, pos: ChunkPos): LevelChunk {.impl: "chunksource_getAvailableChunk".} =
  let chunk = self.getExistingChunk(pos)
  if not chunk.isNil and (int32(chunk.getState()) and 0xff) < 8:
    return nil
  chunk

proc getAvailableChunkAt(self: ChunkSource, pos: BlockPos): LevelChunk {.impl: "chunksource_getAvailableChunkAt".} =
  let chunk = self.getExistingChunk(initChunkPos(pos))
  if not chunk.isNil and (int32(chunk.getState()) and 0xff) < 8:
    return nil
  chunk

proc getStoredChunks(self: ChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "chunksource_getStoredChunks".} =
  self.parent.getStoredChunks2()

proc getStoredChunks2(self: ChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "chunksource_getStoredChunks2".} =
  self.parent.getStoredChunks2()

proc `discard`(self: ChunkSource, chunk: var LevelChunk) {.impl: "chunksource_discard".} =
  if self.parent != nil:
    self.parent.acquireDiscarded(chunk)

proc discard2(self: ChunkSource, chunk: LevelChunk) {.impl: "chunksource_discard2".} =
  var owned = chunk
  if self.parent != nil:
    self.parent.acquireDiscarded(owned)
  if owned != nil:
    owned.destruct()

proc findNearestFeature(self: ChunkSource, kind: StructureFeatureType, region: BlockSource, origin: BlockPos, pos: var BlockPos): bool {.impl: "chunksource_findNearestFeature".} =
  if self.parent == nil: false else: self.parent.findNearestFeature(kind, region, origin, pos)

proc prepareHeights(self: ChunkSource, volume: var BlockVolume, x: int32, z: int32) {.impl: "chunksource_prepareHeights".} =
  if self.parent != nil:
    self.parent.prepareHeights(volume, x, z)

proc saveLiveChunk(self: ChunkSource, chunk: LevelChunk): bool {.impl: "chunksource_saveLiveChunk".} =
  if self.parent == nil: false else: self.parent.saveLiveChunk(chunk)

proc compact(self: ChunkSource) {.impl: "chunksource_compact".} =
  if self.parent != nil:
    self.parent.compact()

proc postProcessMobsAt(self: ChunkSource, region: BlockSource, x: int32, z: int32, random: var Random) {.impl: "chunksource_postProcessMobsAt".} =
  if self.parent != nil:
    self.parent.postProcessMobsAt(region, x, z, random)

proc getMobsAt(self: ChunkSource, region: BlockSource, kind: EntityType, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "chunksource_getMobsAt".} =
  if self.parent == nil: addr Biome.EMPTY_MOBLIST2 else: self.parent.getMobsAt(region, kind, pos)

proc getFeatureTypeAt(self: ChunkSource, pos: BlockPos): StructureFeatureType {.impl: "chunksource_getFeatureTypeAt".} =
  if self.parent == nil: StructureFeatureType.None else: self.parent.getFeatureTypeAt(pos)

proc getStructureTag(self: ChunkSource): CompoundTag {.impl: "chunksource_getStructureTag".} =
  if self.parent == nil: newCompoundTag() else: self.parent.getStructureTag()

proc readStructureTag(self: ChunkSource, tag: CompoundTag) {.impl: "chunksource_readStructureTag".} =
  if self.parent != nil:
    self.parent.readStructureTag(tag)
