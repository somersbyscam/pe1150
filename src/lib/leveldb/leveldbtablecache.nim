import api
import statushelpers

proc deleteEntryCb(key: LeveldbSlice, value: pointer) {.nimcall, raises: [].} =
  Leveldb.deleteEntry(key, value)

proc unrefEntryCb(arg1: pointer, arg2: pointer) {.nimcall, raises: [].} =
  Leveldb.unrefEntry(arg1, arg2)

proc construct(self: var LeveldbTableCache, dbname: string, options: ptr LeveldbOptions, entries: int32) {.impl: "leveldbtablecache_construct".} =
  self.env = options.env
  self.dbname = dbname
  self.options = options
  self.cache = Leveldb.newLRUCache(cast[uint32](entries))

proc destruct(self: var LeveldbTableCache) {.impl: "leveldbtablecache_destruct".} =
  if self.cache != nil:
    self.cache.destruct()

proc findTable(self: var LeveldbTableCache, fileNumber: uint64, fileSize: uint64, handle: ptr ptr LeveldbCacheHandle): LevelDbStatus {.impl: "leveldbtablecache_findTable".} =
  var s: LevelDbStatus
  var buf: array[8, byte]
  Leveldb.encodeFixed64(cast[LeveldbBuf](addr buf[0]), fileNumber)
  let key = ldbSlice(cast[LeveldbBuf](addr buf[0]), 8)
  handle[] = self.cache.lookup(key)
  if handle[] == nil:
    let fname = Leveldb.tableFileName(self.dbname, fileNumber)
    var file: LeveldbRandomAccessFile = nil
    var table: ptr LeveldbTable = nil
    s = self.env.newRandomAccessFile(fname, addr file)
    if not s.ok:
      let oldFname = Leveldb.sstTableFileName(self.dbname, fileNumber)
      if self.env.newRandomAccessFile(oldFname, addr file).ok:
        s = LevelDbStatus()
    if s.ok:
      s = LeveldbTable.open(self.options[], file, fileSize, addr table)
    if not s.ok:

      if file != nil:
        file.destruct()
    else:
      let tf = ldbNew(LeveldbTableAndFile)
      tf.file = file
      tf.table = table
      handle[] = self.cache.insert(key, tf, 1, deleteEntryCb)
  s

proc deleteEntry(T: typedesc[Leveldb], key: LeveldbSlice, value: pointer) {.impl: "leveldbtablecache_deleteEntry".} =
  let tf = cast[ptr LeveldbTableAndFile](value)
  if tf.table != nil:
    destruct(tf.table[])
    ldbDelete(tf.table)
  if tf.file != nil:
    tf.file.destruct()
  ldbDelete(tf)

proc newIterator(self: var LeveldbTableCache, options: LeveldbReadOptions, fileNumber: uint64, fileSize: uint64, tableptr: ptr ptr LeveldbTable): LeveldbIterator {.impl: "leveldbtablecache_newIterator".} =
  if tableptr != nil:
    tableptr[] = nil
  var handle: ptr LeveldbCacheHandle = nil
  let s = self.findTable(fileNumber, fileSize, addr handle)
  if not s.ok:
    return Leveldb.newErrorIterator(s)
  let table = cast[ptr LeveldbTableAndFile](self.cache.value(handle)).table
  result = table[].newIterator(options)
  result.registerCleanup(unrefEntryCb, cast[pointer](self.cache), handle)
  if tableptr != nil:
    tableptr[] = table

proc unrefEntry(T: typedesc[Leveldb], arg1: pointer, arg2: pointer) {.impl: "leveldbtablecache_unrefEntry".} =
  let cache {.cursor.} = cast[LeveldbCache](arg1)
  cache.release(cast[ptr LeveldbCacheHandle](arg2))

proc get(self: var LeveldbTableCache, options: LeveldbReadOptions, fileNumber: uint64, fileSize: uint64, k: LeveldbSlice, arg: pointer, saver: LeveldbTableSaver): LevelDbStatus {.impl: "leveldbtablecache_get".} =
  var handle: ptr LeveldbCacheHandle = nil
  var s = self.findTable(fileNumber, fileSize, addr handle)
  if s.ok:
    let t = cast[ptr LeveldbTableAndFile](self.cache.value(handle)).table
    s = t[].internalGet(options, k, arg, saver)
    self.cache.release(handle)
  s

proc evict(self: var LeveldbTableCache, fileNumber: uint64) {.impl: "leveldbtablecache_evict".} =
  var buf: array[8, byte]
  Leveldb.encodeFixed64(cast[LeveldbBuf](addr buf[0]), fileNumber)
  self.cache.erase(ldbSlice(cast[LeveldbBuf](addr buf[0]), 8))
