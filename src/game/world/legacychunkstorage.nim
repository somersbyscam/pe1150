import api

proc construct(self: LegacyChunkStorage, parent: ChunkSource, levelStorage: LevelStorage, storageVersion: StorageVersion) {.impl: "legacychunkstorage_construct".} =
  construct2(ChunkSource(self), parent)
  self.done = false
  self.noise = initPerlinSimplexNoise(0x15cf0'u32, 5)
  self.levelPath = levelStorage.getFullPath()
  self.importedChunksPath = levelStorage.getFullPath() & "/importedchunks.dat"
  self.regionFile = nil
  self.entitiesFile = nil
  self.storageVersion = storageVersion
  self.pendingEntities = initHashMap[ChunkPos, string](10)
  self.pendingBlockEntities = initHashMap[ChunkPos, string](10)
  self.regionMutex = 0
  self.importedMutex = 0
  self.loadEntities()

proc loadEntities(self: LegacyChunkStorage) {.impl: "legacychunkstorage_loadEntities".} =
  let path = self.levelPath & "/entities.dat"
  let file = stdioFopen(path, "rb")
  if file == nil:
    return
  var magic: array[4, uint8]
  var version = 0'i32
  var size = 0'i32
  discard stdioFread(addr magic[0], 1'u32, 4'u32, file)
  discard stdioFread(addr version, 4'u32, 1'u32, file)
  discard stdioFread(addr size, 4'u32, 1'u32, file)
  let remaining = McFile.getRemainingSize(file)
  if size <= remaining and size > 0:
    var data = newString(size)
    discard stdioFread(addr data[0], 1'u32, uint32(size), file)
    let input = StringByteInput(idx: 0, size: int32(data.len), buffer: addr data)
    let tag = NbtIo.read(input)
    if tag.contains("Entities", TagType(9)):
      let list = tag.getList("Entities")
      var i = 0'i32
      while i < list.size():
        let entry = list.get(i)
        if entry != nil:
          if int32(entry.getId()) == 10:
            let posList = CompoundTag(entry).getList("Pos")
            var pos = Vec3(x: 0, y: 0, z: 0)
            if posList != nil:
              pos.x = posList.getFloat(0)
              pos.y = posList.getFloat(1)
              pos.z = posList.getFloat(2)
            let chunkPos = initChunkPos(pos)
            let buffer = addr self.pendingEntities.mgetOrPut(chunkPos, "")
            Tag.writeNamedTag(entry.getName(), entry, StringByteOutput(buffer: buffer))
          else:
            discard entry.getId()
        inc i
    if tag.contains("TileEntities", TagType(9)):
      let list = tag.getList("TileEntities")
      var i = 0'i32
      while i < list.size():
        let entry = list.get(i)
        if entry != nil:
          if int32(entry.getId()) == 10:
            let x = CompoundTag(entry).getInt("x")
            let y = CompoundTag(entry).getInt("y")
            let z = CompoundTag(entry).getInt("z")
            let chunkPos = initChunkPos(BlockPos(x: x, y: y, z: z))
            let buffer = addr self.pendingBlockEntities.mgetOrPut(chunkPos, "")
            Tag.writeNamedTag(entry.getName(), entry, StringByteOutput(buffer: buffer))
          else:
            discard entry.getId()
        inc i
  discard stdioFclose(file)

proc destruct(self: LegacyChunkStorage) {.impl: "legacychunkstorage_destruct".} =
  self.pendingBlockEntities.clear()
  self.pendingEntities.clear()
  self.entitiesFile = nil
  if self.regionFile != nil:
    self.regionFile.destruct()
  self.regionFile = nil
  self.importedChunksPath = ""
  self.levelPath = ""
  ChunkSource_destruct(self)

proc collectInfo(self: LegacyChunkStorage, a0: ptr bool) {.impl: "legacychunkstorage_collectInfo".} =
  discard

proc isImported(self: LegacyChunkStorage, pos: ChunkPos): bool {.impl: "legacychunkstorage_isImported".} =
  threadMutexLock(addr self.importedMutex)
  defer: threadMutexUnlock(addr self.importedMutex)
  var table: array[256, uint8]
  let file = stdioFopen(self.importedChunksPath, "rb")
  if file == nil:
    return false
  discard stdioFread(addr table[0], 0x100'u32, 1'u32, file)
  discard stdioFclose(file)
  let index = pos.z *% 16 +% pos.x
  if index < 0 or index > 255:
    return false
  table[index] != 0

proc markChunkAsImported(self: LegacyChunkStorage, pos: ChunkPos) {.impl: "legacychunkstorage_markChunkAsImported".} =
  if self.done:
    return
  threadMutexLock(addr self.importedMutex)
  defer: threadMutexUnlock(addr self.importedMutex)
  var table: array[256, uint8]
  let file = stdioFopen(self.importedChunksPath, "rb")
  if file != nil:
    discard stdioFread(addr table[0], 0x100'u32, 1'u32, file)
    discard stdioFclose(file)
  let index = pos.z *% 16 +% pos.x
  if index < 0 or index > 255:
    return
  if table[index] != 0:
    return
  table[index] = 1
  var all = true
  for value in table:
    if value == 0:
      all = false
      break
  if not all:

    let output = stdioFopen(self.importedChunksPath, "wb")
    discard stdioFwrite(addr table[0], 0x100'u32, 1'u32, output)
    discard stdioFclose(output)
    return
  self.done = true

  if self.regionFile.open():
    let file = self.regionFile
    self.regionFile = nil
    if file != nil:
      file.destruct()
  if self.level != nil:
    self.level.upgradeStorageVersion(StorageVersion(SharedConstants.CurrentStorageVersion))
  let imported = self.levelPath & "/importedchunks.dat"
  discard stdioRemove(imported)
  let entities = self.levelPath & "/entities.dat"
  discard stdioRemove(entities)
  let chunks = self.levelPath & "/chunks.dat"
  discard stdioRemove(chunks)
  self.parent.compact()

proc openRegionFile(self: LegacyChunkStorage): bool {.impl: "legacychunkstorage_openRegionFile".} =
  if self.regionFile != nil:
    return true
  let old = self.regionFile
  self.regionFile = newRegionFile(self.levelPath)
  if old != nil:
    old.destruct()
  if not self.regionFile.open():
    let file = self.regionFile
    self.regionFile = nil
    if file != nil:
      file.destruct()
    return false
  true

proc loadChunk(self: LegacyChunkStorage, chunk: LevelChunk): bool {.impl: "legacychunkstorage_loadChunk".} =
  let pos = chunk.getPosition()
  if self.done or self.isImported(pos):
    return false
  threadMutexLock(addr self.regionMutex)
  if self.regionFile == nil:
    self.regionFile = newRegionFile(self.levelPath)
    if not self.regionFile.open():
      let file = self.regionFile
      self.regionFile = nil
      if file != nil:
        file.destruct()
      threadMutexUnlock(addr self.regionMutex)
      return false
  var stream: ptr RakBitStream = nil
  if not self.regionFile.readChunk(pos.x, pos.z, addr stream):
    threadMutexUnlock(addr self.regionMutex)
    return false
  var blocks: array[0x8000, uint8]
  var nibbles: array[0x4000, uint8]
  stream[].resetReadPointer()
  discard stream[].read(cast[ptr char](addr blocks[0]), 0x8000'u32)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: addr blocks[0], dataEnd: cast[ptr uint8](cast[uint](addr blocks[0]) + 0x8000)), 0x80)
  discard stream[].read(cast[ptr char](addr nibbles[0]), 0x4000'u32)

  chunk.setAllBlockData(Buffer_span_NibblePair(data: addr nibbles[0], dataEnd: cast[ptr uint8](cast[uint](addr nibbles[0]) + 0x4000)), cast[int16](0x8000'u16))
  if int32(self.storageVersion) >= 2:

    discard stream[].read(cast[ptr char](addr nibbles[0]), 0x4000'u32)
    discard stream[].read(cast[ptr char](addr nibbles[0]), 0x4000'u32)
  threadMutexUnlock(addr self.regionMutex)

  let streamData = stream.data
  if streamData != nil:
    dealloc(streamData)
  if stream != nil:
    destruct(stream[])
    dealloc(stream)
  discard chunk.getMin()
  for x in 0'u8 .. 15'u8:
    for z in 0'u8 .. 15'u8:
      chunk.setBiome(Biome.plains, ChunkBlockPos(x: x, z: z, y: 0))
  if pos in self.pendingEntities:
    chunk.setPendingEntities(self.pendingEntities.getPtr(pos)[])
    self.pendingEntities.del(pos)
  if pos in self.pendingBlockEntities:

    let data = self.pendingBlockEntities.getPtr(pos)
    let input = StringByteInput(idx: 0, size: int32(data[].len), buffer: data)
    chunk.deserializeBlockExtraData(input)
    self.pendingBlockEntities.del(pos)
  if pos in self.pendingBlockEntities:
    let data = self.pendingBlockEntities.getPtr(pos)
    let input = StringByteInput(idx: 0, size: int32(data[].len), buffer: data)
    chunk.deserializeBlockEntities(input)
    self.pendingBlockEntities.del(pos)
  chunk.setUnsaved()
  discard chunk.changeState(ChunkState(1), ChunkState(6))
  true

proc loadChunk(self: LegacyChunkStorage, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "legacychunkstorage_loadChunkV2".} =
  if not self.loadChunk(chunk):
    ChunkSource_loadChunk(self, chunk, forceImmediateReplacementDataLoad)

proc saveLiveChunk(self: LegacyChunkStorage, chunk: LevelChunk): bool {.impl: "legacychunkstorage_saveLiveChunk".} =
  if self.parent == nil:
    return false
  if not self.parent.saveLiveChunk(chunk):
    return false
  self.markChunkAsImported(chunk.getPosition())
  true

proc acquireDiscarded(self: LegacyChunkStorage, chunk: var LevelChunk) {.impl: "legacychunkstorage_acquireDiscarded".} =
  let pos = chunk.getPosition()
  if self.parent != nil:
    self.parent.acquireDiscarded(chunk)
  if chunk == nil:
    self.markChunkAsImported(pos)
