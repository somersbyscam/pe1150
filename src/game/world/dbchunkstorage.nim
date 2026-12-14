import api
import worldcorehelpers

method onLowMemory(self: DBChunkStorageAppListener) {.raises: [].} =
  self.owner.onLowMemory()

method getStats(self: DBChunkStorageMemoryTracker): MemoryTrackerStats {.raises: [].} =
  self.owner.getStats()

proc newBatch(): ref LeveldbWriteBatch =
  new(result)
  construct(result[])

staticinit 1753:
  constructLocal(DBChunkStorage.threadBatch, proc (): ref LeveldbWriteBatch {.closure, raises: [].} =

    newBatch())
  constructLocal(DBChunkStorage.threadBuffer, proc (): ref string {.closure, raises: [].} =

    new(result))

proc batchLocal(): ref LeveldbWriteBatch =
  DBChunkStorage.threadBatch.getLocal()

proc bufferLocal(): ref string =
  DBChunkStorage.threadBuffer.getLocal()

proc freeBatch(batch: ref LeveldbWriteBatch) =
  destruct(batch[])

proc chunkKey(chunk: LevelChunk): ChunkKey =
  ChunkKey(pos: chunk.getPosition(), id: chunk.getDimensionId())

proc construct(self: DBChunkStorage, parent: ChunkSource, storage: DBStorage) {.impl: "dbchunkstorage_construct".} =
  construct2(ChunkSource(self), parent)
  let listener = DBChunkStorageAppListener(owner: self)
  construct(AppPlatformListener(listener))
  self.platformListener = listener
  let tracker = DBChunkStorageMemoryTracker(owner: self)
  construct(MemoryTracker(tracker), "DBChunkStorage", nil)
  self.memoryTracker = tracker
  self.storage = storage
  self.bufferPool = @[]
  self.pendingWrites = @[]
  self.liveChunksBeingSaved = initHashSetStd[ChunkPos](10)
  self.discardedWhileSaving = initHashMap[ChunkPos, LevelChunk](10)
  self.batch = false
  self.unk7c = 0

proc destruct(self: DBChunkStorage) {.impl: "dbchunkstorage_destruct".} =
  if self.pendingWrites.len != 0:
    self.writeBatch()
  ChunkSource_flushPendingWrites(self)
  TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  for chunk in self.discardedWhileSaving.values:
    if chunk != nil:
      chunk.destruct()
  self.discardedWhileSaving.clear()
  self.liveChunksBeingSaved.clear()
  for chunk in self.pendingWrites:
    if chunk != nil:
      chunk.destruct()
  self.pendingWrites = @[]
  for batch in self.bufferPool:
    if batch != nil:
      freeBatch(batch)
  self.bufferPool = @[]
  MemoryTracker_destruct(self.memoryTracker)
  destruct(self.platformListener)
  ChunkSource_destruct(self)

proc flushPendingWrites(self: DBChunkStorage) {.impl: "dbchunkstorage_flushPendingWrites".} =
  if self.pendingWrites.len != 0:
    self.writeBatch()
  ChunkSource_flushPendingWrites(self)

proc writeBatch(self: DBChunkStorage) {.impl: "dbchunkstorage_writeBatch".} =
  let self {.cursor.} = self
  var chunks: ref seq[LevelChunk]
  new(chunks)
  chunks[] = move(self.pendingWrites)
  self.pendingWrites = @[]
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    let batch = batchLocal()
    batch[].clear()
    while chunks[].len != 0:
      let chunk = chunks[][^1]
      chunk.unk3a = 1
      self.serializeChunk(chunk, batch[])
      chunks[].setLen(chunks[].len - 1)
      if chunk != nil:
        chunk.destruct()
    self.storage.write(batch[])
    true, nil, 0x46, -1)

proc hasChunk(self: DBChunkStorage, key: ChunkKey): bool {.impl: "dbchunkstorage_hasChunk".} =
  let prefix = chunkKeyPrefix(key)
  if self.storage.hasKey(GlobalScope.join(prefix, 0x76)):
    return true
  self.storage.hasKey(GlobalScope.join(prefix, 0x30))

proc loadChunk(self: DBChunkStorage, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "dbchunkstorage_loadChunk".} =
  chunk.setGenerator(self)
  var loadFromParent = not self.hasChunk(chunkKey(chunk))
  if not loadFromParent and not forceImmediateReplacementDataLoad:
    let pos = chunk.getPosition()
    let neighbours = [
      ChunkPos(x: pos.x + 1, z: pos.z + 1), ChunkPos(x: pos.x, z: pos.z + 1), ChunkPos(x: pos.x - 1, z: pos.z + 1),
      ChunkPos(x: pos.x + 1, z: pos.z), ChunkPos(x: pos.x - 1, z: pos.z),
      ChunkPos(x: pos.x + 1, z: pos.z - 1), ChunkPos(x: pos.x, z: pos.z - 1), ChunkPos(x: pos.x - 1, z: pos.z - 1)]
    var found = 0
    for neighbour in neighbours:
      if not self.hasChunk(ChunkKey(pos: neighbour, id: chunk.getDimensionId())):
        break
      inc found
    loadFromParent = found != 8
  if loadFromParent:
    ChunkSource_loadChunk(self, chunk, forceImmediateReplacementDataLoad)
    chunk.changeTerrainDataState(ChunkTerrainDataState(0), ChunkTerrainDataState(2))
  else:
    discard chunk.changeState(ChunkState(1), ChunkState(4))
    chunk.changeTerrainDataState(ChunkTerrainDataState(0), ChunkTerrainDataState(4))

proc loadChunkFromDB(self: DBChunkStorage, chunk: LevelChunk): bool {.impl: "dbchunkstorage_loadChunkFromDB".} =
  var input: KeyValueInput
  let key = chunkKey(chunk)
  let state = chunk.getState()
  if self.storage.read(chunkKeyPrefix(key), input):
    let fresh = newLevelChunk(chunk.getDimension(), chunk.getPosition(), chunk.isReadOnly())
    discard chunk.assign(fresh)
    fresh.destruct()
    chunk.setGenerator(self)
    if chunk.deserialize(input):
      chunk.unk3a = 1
      discard chunk.changeState(ChunkState(0), state)
      chunk.changeTerrainDataState(ChunkTerrainDataState(0), ChunkTerrainDataState(4))
      result = true

proc postProcess(self: DBChunkStorage, view: ChunkViewSource): bool {.impl: "dbchunkstorage_postProcess".} =
  let area = view.getArea()
  let chunk = view.getExistingChunk(ChunkPos(x: area.bounds.min.x + 1, z: area.bounds.min.z + 1))
  if int32(chunk.getTerrainDataState()) == 2:
    if self.parent != nil and not self.parent.postProcess(view):
      return false
    chunk.changeTerrainDataState(ChunkTerrainDataState(2), ChunkTerrainDataState(4))
  true

proc applyChunkFixup(self: DBChunkStorage, chunk: LevelChunk) {.impl: "dbchunkstorage_applyChunkFixup".} =
  if chunk.getLoadedFormat() < 2:
    if int32(self.level.getLevelData().getGenerator()) == 2:
      for x in 0'u8 .. 15'u8:
        for z in 0'u8 .. 15'u8:
          chunk.setBiome(Biome.plains, ChunkBlockPos(x: x, z: z, y: 0))
  chunk.upgradeFix()
  chunk.changeTerrainDataState(ChunkTerrainDataState(1), ChunkTerrainDataState(5))

proc checkAndReplaceChunk(self: DBChunkStorage, chunk: LevelChunk) {.impl: "dbchunkstorage_checkAndReplaceChunk".} =
  if int32(chunk.getTerrainDataState()) != 5:
    if self.hasChunk(chunkKey(chunk)):
      discard self.loadChunkFromDB(chunk)
    if chunk.needsUpgradeFix():
      chunk.changeTerrainDataState(ChunkTerrainDataState(4), ChunkTerrainDataState(1))
      self.applyChunkFixup(chunk)
    if int32(chunk.getTerrainDataState()) != 5:
      chunk.changeTerrainDataState(ChunkTerrainDataState(4), ChunkTerrainDataState(5))

proc hintDiscardBatchBegin(self: DBChunkStorage) {.impl: "dbchunkstorage_hintDiscardBatchBegin".} =
  self.batch = true

proc serializeChunk(self: DBChunkStorage, chunk: LevelChunk, batch: var LeveldbWriteBatch) {.impl: "dbchunkstorage_serializeChunk".} =
  let buffer = bufferLocal()
  let output = StringByteOutput(buffer: addr buffer[])
  let prefix = chunkKeyPrefix(chunkKey(chunk))
  buffer[].setLen(0)
  output.writeByte(cast[int8](SharedConstants.CurrentLevelChunkFormat))
  batch.put(ldbSlice(GlobalScope.join(prefix, 0x76)), ldbSlice(buffer[]))
  var stored = self.storage.hasKey(GlobalScope.join(prefix, 0x2d))
  if not stored:
    stored = self.storage.hasKey(GlobalScope.join(prefix, 0x2e))
  let kept = cast[uint32](chunk.countSubChunksAfterPrune())
  var write2D = kept < cast[uint32](ashr(cast[int32](chunk.subChunkCount shl 2), 2))
  let top = chunk.max.y
  if cast[uint32](top + 0x10) >= 0x1f'u32:
    let count = cast[uint32](ashr(top + 1 + cast[int32](cast[uint32](ashr(top + 1, 31)) shr 28), 4))
    var i = 0'u32
    while true:
      if i < kept:
        if not stored or chunk.subChunks[i].dirtyTicksCounter.totalTime >= 0:
          buffer[].setLen(0)
          chunk.subChunks[i][].serialize(output)
          batch.put(ldbSlice(GlobalScope.join(prefix, 0x2f, i)), ldbSlice(buffer[]))
          write2D = true
      else:
        batch.delete(ldbSlice(GlobalScope.join(prefix, 0x2f, i)))
      inc i
      if i == count:
        break
  if write2D:
    buffer[].setLen(0)
    chunk.serialize2DMaps(output)
    batch.put(ldbSlice(GlobalScope.join(prefix, 0x2d)), ldbSlice(buffer[]))
  if chunk.dirtyCounters[3].totalTime >= 0:
    if chunk.hasEntitiesToSerialize():
      buffer[].setLen(0)
      chunk.serializeEntities(output)
      batch.put(ldbSlice(GlobalScope.join(prefix, 0x32)), ldbSlice(buffer[]))
    else:
      batch.delete(ldbSlice(GlobalScope.join(prefix, 0x32)))
  if chunk.dirtyCounters[1].totalTime >= 0 or not stored:
    if chunk.blockEntities.len == 0:
      batch.delete(ldbSlice(GlobalScope.join(prefix, 0x31)))
    else:
      buffer[].setLen(0)
      chunk.serializeBlockEntities(output)
      batch.put(ldbSlice(GlobalScope.join(prefix, 0x31)), ldbSlice(buffer[]))
  if chunk.dirtyCounters[2].totalTime >= 0:
    if chunk.hasAnyBlockExtraData():
      buffer[].setLen(0)
      chunk.serializeBlockExtraData(output)
      batch.put(ldbSlice(GlobalScope.join(prefix, 0x34)), ldbSlice(buffer[]))
    else:
      batch.delete(ldbSlice(GlobalScope.join(prefix, 0x34)))
  if chunk.dirtyCounters[0].totalTime >= 0:
    if chunk.hasAnyBiomeStates():
      buffer[].setLen(0)
      chunk.serializeBiomeStates(output)
      batch.put(ldbSlice(GlobalScope.join(prefix, 0x35)), ldbSlice(buffer[]))
    else:
      batch.delete(ldbSlice(GlobalScope.join(prefix, 0x35)))
  if chunk.dirtyCounters[4].totalTime >= 0:
    if chunk.getTickQueueConst()[].isEmpty():
      batch.delete(ldbSlice(GlobalScope.join(prefix, 0x33)))
    else:
      buffer[].setLen(0)
      chunk.serializeTicks(output)
      batch.put(ldbSlice(GlobalScope.join(prefix, 0x33)), ldbSlice(buffer[]))
  buffer[].setLen(0)
  chunk.serializeFinalization(output)
  batch.put(ldbSlice(GlobalScope.join(prefix, 0x36)), ldbSlice(buffer[]))
  if chunk.getLoadedFormat() < 3:
    batch.delete(ldbSlice(GlobalScope.join(prefix, 0x30)))

proc acquireDiscarded(self: DBChunkStorage, chunk: var LevelChunk) {.impl: "dbchunkstorage_acquireDiscarded".} =
  let pos = chunk.getPosition()
  if pos in self.liveChunksBeingSaved:

    let old = self.discardedWhileSaving.getOrDefault(pos)
    self.discardedWhileSaving.mgetOrPut(pos, nil) = chunk
    chunk = nil
    if old != nil:
      old.destruct()
    return
  if int32(chunk.getState()) != 8:
    return
  if chunk.isDirty():
    self.pendingWrites.add chunk
    chunk = nil
    if not self.batch or self.pendingWrites.len > 0x14:
      self.writeBatch()
    return
  let dropped = chunk
  chunk = nil
  if dropped != nil:
    dropped.destruct()

proc hintDiscardBatchEnd(self: DBChunkStorage) {.impl: "dbchunkstorage_hintDiscardBatchEnd".} =
  self.batch = false
  if self.pendingWrites.len != 0:
    self.writeBatch()

proc getBuffer(self: DBChunkStorage): ref LeveldbWriteBatch {.impl: "dbchunkstorage_getBuffer".} =
  if self.bufferPool.len == 0:
    return newBatch()
  result = self.bufferPool[^1]
  self.bufferPool.setLen(self.bufferPool.len - 1)
  result[].clear()

proc saveLiveChunk(self: DBChunkStorage, chunk: LevelChunk): bool {.impl: "dbchunkstorage_saveLiveChunk".} =
  let self {.cursor.} = self
  let pos = chunk.getPosition()
  if pos in self.liveChunksBeingSaved:
    return false
  let batch = self.getBuffer()
  self.liveChunksBeingSaved.incl(pos)
  self.serializeChunk(chunk, batch[])
  chunk.unk3a = 1
  chunk.setSaved()
  let task = proc (): bool {.closure, raises: [].} =
    self.storage.write(batch[])
    true
  let done = proc () {.closure, raises: [].} =
    if self.bufferPool.len < 32 and batch[].capacity() <= 256 * 1024:
      self.bufferPool.add batch
    else:
      freeBatch(batch)
    self.liveChunksBeingSaved.excl(pos)
    if pos in self.discardedWhileSaving:
      let waiting = self.discardedWhileSaving.getOrDefault(pos)
      self.discardedWhileSaving.del(pos)
      if waiting != nil:
        waiting.destruct()
  TaskGroup.DISK.queue(task, done, 0x3c, -1)
  true

proc onLowMemory(self: DBChunkStorage) {.impl: "dbchunkstorage_onLowMemory".} =
  for batch in self.bufferPool:
    if batch != nil:
      freeBatch(batch)
  self.bufferPool.setLen(0)

proc compact(self: DBChunkStorage) {.impl: "dbchunkstorage_compact".} =
  let self {.cursor.} = self
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    self.storage.db.compactRange(nil, nil)
    ChunkSource_compact(self)
    true, nil, 10, -1)

proc getStats(self: DBChunkStorage): MemoryTrackerStats {.impl: "dbchunkstorage_getStats".} =
  for batch in self.bufferPool:
    result.bytes += cast[int32](batch[].capacity())
    inc result.count
  for batch in DBChunkStorage.threadBatch.locals:
    result.bytes += cast[int32](batch[].capacity())
    inc result.count
  for buffer in DBChunkStorage.threadBuffer.locals:
    result.bytes += int32(buffer[].len)
    inc result.count

proc findNearestFeature(self: DBChunkStorage, kind: StructureFeatureType, region: BlockSource, origin: BlockPos, pos: var BlockPos): bool {.impl: "dbchunkstorage_findNearestFeature".} =
  self.parent.findNearestFeature(kind, region, origin, pos)
