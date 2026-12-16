import api
import std/strutils

method onLowMemory(self: DBStorageAppListener) {.raises: [].} =
  self.owner.onLowMemory()

proc getPlayerFilename(levelPath: string, name: string): string =
  var lower = name
  for c in lower.mitems:
    c = toLowerAscii(c)
  levelPath & "/players/" & lower & ".dat"

proc tryRepair(self: DBStorage, path: string): bool {.impl: "dbstorage_tryRepair".} =
  let status = Leveldb.repairDB(path, self.options.options)
  not status.failed

proc construct(self: DBStorage, levelId: string, path: string, a2: string, a3: string) {.impl: "dbstorage_construct".} =
  let listener = DBStorageAppListener(owner: self)
  construct(AppPlatformListener(listener), false)
  self.platformListener = listener
  self.encryptedEnv = nil
  self.env = nil
  self.filterPolicy = nil
  self.cache = nil
  self.compressor = nil
  self.options = DBStorageOptions()
  construct(self.options.options)
  self.options.read = LeveldbReadOptions(verifyChecksums: false, fillCache: true, snapshot: nil)
  self.options.write = LeveldbWriteOptions(sync: false)
  self.db = nil
  self.state = LevelStorageState(code: 0, message: "")
  self.levelId = levelId
  self.fullPath = path
  self.readBuffer = ""
  self.dbPath = ""
  self.unk40 = false
  initListener(self.platformListener, 0.5'f32)
  self.dbPath = path & "/db"
  if a3.len != 0:
    self.encryptedEnv = newEncryptedProxyEnv(LeveldbEnv.default(), a2, a3)
    self.env = newBackupProxyEnv(self.encryptedEnv)
  else:
    self.env = newBackupProxyEnv(LeveldbEnv.default())
  if not McFile.folderExists(self.dbPath):
    discard McFile.createFolder(self.dbPath)
  discard stdioRemove(self.dbPath & "/LOCK")
  discard stdioRemove(self.dbPath & "/LOG")
  let current = self.dbPath & "/CURRENT"
  if McFile.exists(current):
    var content = ""
    let status = Leveldb.readFileToString(self.env, current, addr content)
    if status.failed or content.find("MANIFEST") < 0:
      self.state.code = 3
      self.state.message = "failed to read CURRENT file"
      return
  let memory = AppPlatform.singleton().getAvailableMemory()
  let oldPolicy = self.filterPolicy
  self.filterPolicy = Leveldb.newBloomFilterPolicy(10)
  if oldPolicy != nil:
    oldPolicy.destruct()
  var cacheCapacity = 0x1400000'u32
  if memory > 0xe600000'i64:
    cacheCapacity = 0x2800000'u32
  if memory > 0x80000000'i64:
    cacheCapacity = 0x5000000'u32
  let oldCache = self.cache
  self.cache = Leveldb.newLRUCache(cacheCapacity)
  if oldCache != nil:
    oldCache.destruct()
  self.options.options.blockSize = 0x28000
  self.options.options.createIfMissing = true
  self.options.options.infoLog = NullLogger.instance
  self.options.options.filterPolicy = self.filterPolicy
  self.options.options.blockCache = self.cache
  self.options.options.writeBufferSize = if memory > 0xe600000'i64: 0x400000'u32 else: 0x100000'u32
  self.options.options.env = self.env

  let oldCompressor = self.compressor
  self.compressor = LeveldbZlibCompressor(inputBytes: 0, compressedBytes: 0, uniqueCompressionID: 2, compressionLevel: -1)
  if oldCompressor != nil:
    oldCompressor.destruct()
  self.options.options.compressors[0] = unowned(self.compressor)
  var opened: LeveldbDB = nil
  var status = LeveldbDB.open(self.options.options, self.dbPath, addr opened)
  if status.failed:
    if self.tryRepair(self.dbPath):
      status = LeveldbDB.open(self.options.options, self.dbPath, addr opened)
  if not status.failed:
    let oldDb = self.db
    self.db = opened
    if oldDb != nil:
      oldDb.destruct()
  const stateCodes = [0'i32, 2, 1, 4, 5, 3]
  let code = if status.failed: int32(status.code) else: 0'i32
  self.state.code = if cast[uint32](code) < 6'u32: stateCodes[code] else: 6

  self.state.message = status.toString()

proc destruct(self: DBStorage) {.impl: "dbstorage_destruct".} =
  if self.db != nil:
    self.db.destruct()
  self.db = nil
  self.options = nil
  if self.compressor != nil:
    self.compressor.destruct()
  self.compressor = nil
  if self.filterPolicy != nil:
    self.filterPolicy.destruct()
  self.filterPolicy = nil
  if self.cache != nil:
    self.cache.destruct()
  self.cache = nil
  if self.encryptedEnv != nil:
    self.encryptedEnv.destruct()
  self.encryptedEnv = nil
  if self.env != nil:
    self.env.destruct()
  self.env = nil
  destruct(self.platformListener)
  LevelStorage_destruct(LevelStorage(self))

proc getState(self: DBStorage): LevelStorageState {.impl: "dbstorage_getState".} =
  self.state

proc loadLevelData(self: DBStorage, data: LevelData): bool {.impl: "dbstorage_loadLevelData".} =
  ExternalFileLevelStorage.readLevelDataFromFile(self.fullPath, data)

proc saveLevelData(self: DBStorage, data: LevelData) {.impl: "dbstorage_saveLevelData".} =
  ExternalFileLevelStorage.saveLevelData(self.fullPath, data)

proc savePlayerDataSync(self: DBStorage, key: string, data: string) {.impl: "dbstorage_savePlayerDataSync".} =
  let storageKey = self.playerKey(key)
  if storageKey in self.pendingPlayerWrites:
    TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  self.write(storageKey, data)

proc write(self: DBStorage, key: string, value: string) {.impl: "dbstorage_write".} =
  let status = self.db.put(self.options.write, ldbSlice(key), ldbSlice(value))
  discard self.checkStatusValid(status)

proc playerKey(self: DBStorage, name: string): string {.impl: "dbstorage_playerKey".} =
  if name.len == 0 or name == LevelStorage.LOCAL_PLAYER_TAG:
    LevelStorage.LOCAL_PLAYER_TAG
  else:
    "player_" & name

proc read(self: DBStorage, key: string, output: var KeyValueInput): bool {.impl: "dbstorage_read".} =
  if self.db == nil:
    return false
  let cursor = self.db.newIterator(self.options.read)
  let prefix = ldbSlice(key)
  cursor.seek(prefix)
  var valid = cursor.valid()
  while valid:
    let itemKey = cursor.key()
    if itemKey.size < prefix.size or ldbMemcmp(itemKey.data, prefix.data, prefix.size) != 0:
      break

    let rest = LeveldbSlice(data: ldbAt(itemKey.data, prefix.size), size: itemKey.size - prefix.size)
    let value = cursor.value()
    let start = int32(output.buffer.len)
    output.entries.add(KeyValueEntry(key: ldbToString(rest), start: start,
      stop: start +% cast[int32](value.size)))
    ldbAppend(addr output.buffer, value.data, value.size)
    cursor.next()
    valid = cursor.valid()
  cursor.destruct()
  output.entries.len != 0

proc read(self: DBStorage, key: string, output: var string): bool {.impl: "dbstorage_readV2".} =
  let status = self.db.get(self.options.read, ldbSlice(key), addr output)
  not status.failed and output.len != 0

proc read(self: DBStorage, key: string): bool {.impl: "dbstorage_readV3".} =
  self.readBuffer.setLen(0)
  self.read(key, self.readBuffer)

proc loadData(self: DBStorage, key: string): string {.impl: "dbstorage_loadData".} =
  if self.read(key):
    self.readBuffer
  else:
    ""

proc isCorrupted(self: DBStorage): bool {.impl: "dbstorage_isCorrupted".} =
  self.state.code == 1

proc hasKey(self: DBStorage, key: string): bool {.impl: "dbstorage_hasKey".} =
  let status = self.db.get(self.options.read, ldbSlice(key), nil)
  not status.failed

proc checkStatusValid(self: DBStorage, status: LevelDbStatus): bool {.impl: "dbstorage_checkStatusValid".} =
  if not status.failed:
    return true
  self.state.code = 1
  self.state.message = status.toString()
  false

proc write(self: DBStorage, batch: var LeveldbWriteBatch) {.impl: "dbstorage_writeV2".} =
  let status = self.db.write(self.options.write, addr batch)
  discard self.checkStatusValid(status)

proc hasAnyKeyWithPrefix(self: DBStorage, prefix: LeveldbSlice): bool {.impl: "dbstorage_hasAnyKeyWithPrefix".} =
  let cursor = self.db.newIterator(self.options.read)
  cursor.seek(prefix)
  if cursor.valid():
    let found = cursor.key()
    result = found.size >= prefix.size and ldbMemcmp(found.data, prefix.data, prefix.size) == 0
  cursor.destruct()

proc queuePlayerWrite(self: DBStorage, key: string, snapshot: ref string) {.raises: [].} =
  # only the game thread owns the pending snapshots
  let task = proc (): bool {.closure, raises: [].} =
    if self.unk40: return true
    if self.db == nil: return false
    self.write(key, snapshot[])
    true
  let done = proc () {.closure, raises: [].} =
    let latest = self.pendingPlayerWrites.getOrDefault(key)
    if latest == snapshot:
      self.pendingPlayerWrites.del(key)
    elif latest != nil:
      self.queuePlayerWrite(key, latest)
  TaskGroup.DISK.queue(task, done, 1, -1)

proc writeAsync(self: DBStorage, key: string, value: string) {.impl: "dbstorage_writeAsync".} =
  if key.startsWith("player_"):
    let snapshot = new(string)
    snapshot[] = value
    let pending = key in self.pendingPlayerWrites
    self.pendingPlayerWrites[key] = snapshot
    if not pending: self.queuePlayerWrite(key, snapshot)
    return
  let self {.cursor.} = self
  let storedKey = key
  let storedValue = value
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    if self.unk40:
      return true
    if self.db == nil:
      return false
    self.write(storedKey, storedValue)
    true, nil, 1, -1)

proc savePlayerData(self: DBStorage, key: string, data: string) {.impl: "dbstorage_savePlayerData".} =
  self.writeAsync(self.playerKey(key), data)

proc saveData(self: DBStorage, key: string, data: string) {.impl: "dbstorage_saveData".} =
  self.writeAsync(key, data)

proc writeTag(self: DBStorage, key: string, tag: CompoundTag) {.impl: "dbstorage_writeTag".} =
  self.readBuffer.setLen(0)
  Tag.writeNamedTag(tag.getName(), tag, StringByteOutput(buffer: addr self.readBuffer))
  self.write(key, self.readBuffer)

proc readTag(self: DBStorage, key: string): CompoundTag {.impl: "dbstorage_readTag".} =
  self.readBuffer.setLen(0)
  let pending = if key.startsWith("player_"): self.pendingPlayerWrites.getOrDefault(key) else: nil
  if pending != nil:
    self.readBuffer = pending[]
  elif not self.read(key, self.readBuffer):
    return nil
  if self.readBuffer.len == 0:
    return nil
  var stream: RakBitStream
  construct(stream, cast[ptr uint8](addr self.readBuffer[0]), uint32(self.readBuffer.len), false)
  result = NbtIo.read(RakDataInput(stream: addr stream))
  destruct(stream)

proc asyncWriteTag(self: DBStorage, key: string, tag: CompoundTag) {.impl: "dbstorage_asyncWriteTag".} =
  var bytes = ""
  Tag.writeNamedTag(tag.getName(), tag, StringByteOutput(buffer: addr bytes))
  self.writeAsync(key, bytes)

proc createChunkStorage(self: DBStorage, source: ChunkSource, version: StorageVersion): ChunkSource {.impl: "dbstorage_createChunkStorage".} =
  let chunks = newDBChunkStorage(source, self)
  result = chunks
  if int32(version) < 4:
    result = newLegacyChunkStorage(chunks, self, version)

proc legacyLoadClientPlayer(self: DBStorage, name: string): CompoundTag {.impl: "dbstorage_legacyLoadClientPlayer".} =
  let directory = self.fullPath & "/players/"
  let filename = getPlayerFilename(self.fullPath, name)
  discard filename
  let file = stdioFopen(filename, "rb")
  if file == nil:
    return nil
  var size = 0'i32
  var magic: array[4, uint8]
  var version = 0'i32
  discard stdioFread(addr magic[0], 1'u32, 4'u32, file)
  discard stdioFread(addr version, 4'u32, 1'u32, file)
  discard stdioFread(addr size, 4'u32, 1'u32, file)
  let remaining = McFile.getRemainingSize(file)
  if size > remaining or size <= 0:
    discard stdioFclose(file)
    return nil
  var data = newString(size)
  discard stdioFread(addr data[0], 1'u32, uint32(size), file)
  discard stdioFclose(file)
  discard stdioRemove(filename)
  discard McFile.deleteEmptyDirectory(directory)
  NbtIo.read(StringByteInput(idx: 0, size: int32(data.len), buffer: addr data))

proc legacyLoadPlayer(self: DBStorage, name: string): CompoundTag {.impl: "dbstorage_legacyLoadPlayer".} =
  let data = newLevelData()
  if name.len == 0:
    if not self.loadLevelData(data):
      return nil
    if data.getLoadedPlayerTag().isEmpty():
      return nil
    result = data.getLoadedPlayerTag().clone()
  else:
    result = self.legacyLoadClientPlayer(name)
  if result != nil:
    self.asyncWriteTag(self.playerKey(name), result)

proc playerKey(self: DBStorage, player: Player): string {.impl: "dbstorage_playerKeyV2".} =
  self.playerKey(if player.isLocalPlayer(): LevelStorage.LOCAL_PLAYER_TAG else: player.unk1064)

proc loadPlayerData(self: DBStorage, key: string, a1: string): CompoundTag {.impl: "dbstorage_loadPlayerData".} =
  result = self.readTag(self.playerKey(key))
  if result == nil:
    result = self.readTag(self.playerKey(a1))
    if result == nil:
      result = self.legacyLoadPlayer(key)

proc loadLocalPlayerData(self: DBStorage): CompoundTag {.impl: "dbstorage_loadLocalPlayerData".} =
  result = self.readTag(LevelStorage.LOCAL_PLAYER_TAG)
  if result == nil:
    result = self.legacyLoadPlayer("")

proc save(self: DBStorage, player: Player) {.impl: "dbstorage_save".} =
  if not player.isRemoved():
    let tag = newCompoundTag()
    discard player.save(tag)
    self.asyncWriteTag(self.playerKey(player), tag)

proc save(self: DBStorage, entity: Entity) {.impl: "dbstorage_saveV2".} =
  if not entity.isRemoved():
    let tag = newCompoundTag()
    discard entity.save(tag)

    self.asyncWriteTag(GlobalScope.entityTypeToString(EntityType(entity.getEntityTypeId()), EntityTypeNamespaceRules(0)), tag)

proc loadAllPlayerIDs(self: DBStorage): seq[string] {.impl: "dbstorage_loadAllPlayerIDs".} =
  if self.hasKey(LevelStorage.LOCAL_PLAYER_TAG):
    result.add(LevelStorage.LOCAL_PLAYER_TAG)
  var input: KeyValueInput
  discard self.read("player_", input)
  for entry in input.entries:
    result.add(entry.key)

proc pauseModificationsAndGetFiles(self: DBStorage): seq[string] {.impl: "dbstorage_pauseModificationsAndGetFiles".} =
  let directory = self.fullPath & "/db"
  var files = self.env.pauseModificationsAndGetFiles(directory)
  if files.len == 0:
    return files
  var i = 0
  while true:
    files[i] = "db/" & files[i]
    let info = McFile.getFileStat(self.fullPath & "/" & files[i])
    if McFile.isDirectory(info):
      files.delete(i)
    else:
      inc i
    if i == files.len:
      break
  for name in ExternalFileLevelStorage.getImportantFiles():
    if McFile.exists(self.fullPath & "/" & name):
      files.add(name)
  for name in files.mitems:
    name = self.levelId & "/" & name
  files

proc resumeModifications(self: DBStorage) {.impl: "dbstorage_resumeModifications".} =
  self.env.resumeModifications()

proc compactStorage(self: DBStorage) {.impl: "dbstorage_compactStorage".} =
  self.db.compactRange(nil, nil)

proc syncAndSuspendStorage(self: DBStorage) {.impl: "dbstorage_syncAndSuspendStorage".} =
  self.db.suspendCompaction()
  TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  self.db.suspendCompaction()

proc resumeStorage(self: DBStorage) {.impl: "dbstorage_resumeStorage".} =
  self.db.resumeCompaction()

proc onLowMemory(self: DBStorage) {.impl: "dbstorage_onLowMemory".} =
  if self.db != nil:
    self.cache.prune()

proc getFullPath(self: DBStorage): string {.impl: "dbstorage_getFullPath".} =
  self.fullPath

proc getLevelId(self: DBStorage): string {.impl: "dbstorage_getLevelId".} =
  self.levelId
