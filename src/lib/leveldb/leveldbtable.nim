import api

proc deleteBlockOf(blk: ptr LeveldbBlock) =
  blk[].destruct()
  dealloc(blk)

proc open(T: typedesc[LeveldbTable], a0: LeveldbOptions, a1: LeveldbRandomAccessFile, a2: uint64, a3: ptr ptr LeveldbTable): LevelDbStatus {.impl: "leveldbtable_open".} =
  a3[] = nil
  if a2 < 48:
    return ldbMakeStatus(ldbStatusCorruption, "file is too short to be an sstable")
  var footerSpace: array[48, byte]
  var footerInput: LeveldbSlice
  var s = a1.read(a2 - 48, 48, addr footerInput, cast[ptr char](addr footerSpace[0]))
  if s.failed:
    return s
  var footer = LeveldbFooter(metaindexHandle: LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64),
    indexHandle: LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64))
  s = footer.decodeFrom(addr footerInput)
  if s.failed:
    return s
  var contents: LeveldbBlockContents
  var indexBlock: ptr LeveldbBlock = nil
  var opt = ldbReadOptions()
  if a0.paranoidChecks:
    opt.verifyChecksums = true
  s = Leveldb.readBlock(a1, a0, opt, footer.indexHandle, addr contents)
  if not s.failed:
    indexBlock = create(LeveldbBlock)
    indexBlock[].construct(contents)
  if not s.failed:
    let rep = LeveldbTableRep()
    rep.options.construct()
    rep.options = a0
    rep.file = a1
    rep.metaindexHandle = footer.metaindexHandle
    rep.indexBlock = indexBlock
    rep.cacheId = if a0.blockCache != nil: a0.blockCache.newId() else: 0
    rep.filterData = nil
    rep.filter = nil
    let table = create(LeveldbTable)
    table.rep = rep
    a3[] = table
    table[].readMeta(footer)
  elif indexBlock != nil:
    deleteBlockOf(indexBlock)
  s

proc readMeta(self: var LeveldbTable, a0: LeveldbFooter) {.impl: "leveldbtable_readMeta".} =
  let rep = self.rep
  if rep.options.filterPolicy == nil:
    return

  var opt = ldbReadOptions()
  if rep.options.paranoidChecks:
    opt.verifyChecksums = true
  var contents: LeveldbBlockContents
  if Leveldb.readBlock(rep.file, rep.options, opt, a0.metaindexHandle, addr contents).failed:

    return
  let meta = create(LeveldbBlock)
  meta[].construct(contents)
  let iter = meta[].newIterator(Leveldb.bytewiseComparator())
  var key = "filter."
  key.add $rep.options.filterPolicy.name()
  iter.seek(ldbSlice(key))
  if iter.valid() and ldbEquals(iter.key(), ldbSlice(key)):
    self.readFilter(iter.value())
  iter.destruct()
  deleteBlockOf(meta)

proc readFilter(self: var LeveldbTable, a0: LeveldbSlice) {.impl: "leveldbtable_readFilter".} =
  let rep = self.rep
  var v = a0
  var filterHandle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
  if filterHandle.decodeFrom(addr v).failed:
    return

  var opt = ldbReadOptions()
  if rep.options.paranoidChecks:
    opt.verifyChecksums = true
  var blk: LeveldbBlockContents
  if Leveldb.readBlock(rep.file, rep.options, opt, filterHandle, addr blk).failed:
    return
  if blk.heapAllocated:
    rep.filterData = blk.data.data
  rep.filter = create(LeveldbFilterBlockReader)
  rep.filter[].construct(rep.options.filterPolicy, blk.data)

proc destruct(self: var LeveldbTable) {.impl: "leveldbtable_destruct".} =
  let rep = self.rep
  if rep != nil:

    if rep.filter != nil:
      dealloc(rep.filter)
    if rep.filterData != nil:
      dealloc(rep.filterData)
    if rep.indexBlock != nil:
      deleteBlockOf(rep.indexBlock)
    self.rep = nil

proc blockReader(T: typedesc[LeveldbTable], a0: pointer, a1: LeveldbReadOptions, a2: LeveldbSlice): LeveldbIterator {.impl: "leveldbtable_blockReader".} =
  let table = cast[ptr LeveldbTable](a0)
  let blockCache = table.rep.options.blockCache
  var blk: ptr LeveldbBlock = nil
  var cacheHandle: ptr LeveldbCacheHandle = nil
  var handle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
  var input = a2
  var s = handle.decodeFrom(addr input)
  if not s.failed:
    var contents: LeveldbBlockContents
    if blockCache != nil:
      var cacheKeyBuffer: array[16, byte]
      Leveldb.encodeFixed64(cast[LeveldbBuf](addr cacheKeyBuffer[0]), table.rep.cacheId)
      Leveldb.encodeFixed64(cast[LeveldbBuf](addr cacheKeyBuffer[8]), handle.offset)
      let key = LeveldbSlice(data: cast[LeveldbBuf](addr cacheKeyBuffer[0]), size: 16)
      cacheHandle = blockCache.lookup(key)
      if cacheHandle != nil:
        blk = cast[ptr LeveldbBlock](blockCache.value(cacheHandle))
      else:
        s = Leveldb.readBlock(table.rep.file, table.rep.options, a1, handle, addr contents)
        if not s.failed:
          blk = create(LeveldbBlock)
          blk[].construct(contents)
          if contents.cachable and a1.fillCache:
            cacheHandle = blockCache.insert(key, blk, blk[].size, proc (k: LeveldbSlice, v: pointer) {.nimcall, raises: [].} =
              Leveldb.deleteCachedBlock(k, v))
    else:
      s = Leveldb.readBlock(table.rep.file, table.rep.options, a1, handle, addr contents)
      if not s.failed:
        blk = create(LeveldbBlock)
        blk[].construct(contents)
  var iter: LeveldbIterator
  if blk != nil:
    iter = blk[].newIterator(table.rep.options.comparator)
    if cacheHandle == nil:
      iter.registerCleanup(proc (x: pointer, y: pointer) {.nimcall, raises: [].} = Leveldb.deleteBlock(x, y), blk, nil)
    else:
      GC_ref(blockCache)
      iter.registerCleanup(proc (x: pointer, y: pointer) {.nimcall, raises: [].} = Leveldb.releaseBlock(x, y),
        cast[pointer](blockCache), cast[pointer](cacheHandle))
  else:
    iter = Leveldb.newErrorIterator(s)
  iter

proc deleteCachedBlock(T: typedesc[Leveldb], a0: LeveldbSlice, a1: pointer) {.impl: "leveldbtable_deleteCachedBlock".} =
  deleteBlockOf(cast[ptr LeveldbBlock](a1))

proc deleteBlock(T: typedesc[Leveldb], a0: pointer, a1: pointer) {.impl: "leveldbtable_deleteBlock".} =
  deleteBlockOf(cast[ptr LeveldbBlock](a0))

proc releaseBlock(T: typedesc[Leveldb], a0: pointer, a1: pointer) {.impl: "leveldbtable_releaseBlock".} =
  let cache {.cursor.} = cast[LeveldbCache](a0)
  cache.release(cast[ptr LeveldbCacheHandle](a1))
  GC_unref(cache)

proc newIterator(self: var LeveldbTable, a0: LeveldbReadOptions): LeveldbIterator {.impl: "leveldbtable_newIterator".} =
  Leveldb.newTwoLevelIterator(self.rep.indexBlock[].newIterator(self.rep.options.comparator),
    proc (arg: pointer, o: LeveldbReadOptions, v: LeveldbSlice): LeveldbIterator {.nimcall, raises: [].} =
      LeveldbTable.blockReader(arg, o, v),
    cast[pointer](addr self), a0)

proc internalGet(self: var LeveldbTable, a0: LeveldbReadOptions, a1: LeveldbSlice, a2: pointer, a3: LeveldbTableSaver): LevelDbStatus {.impl: "leveldbtable_internalGet".} =
  let rep = self.rep
  let iiter = rep.indexBlock[].newIterator(rep.options.comparator)
  iiter.seek(a1)
  if iiter.valid():
    var handleValue = iiter.value()
    let filter = rep.filter
    var handle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
    if filter != nil and not handle.decodeFrom(addr handleValue).failed and
        not filter[].keyMayMatch(handle.offset, a1):

      discard
    else:
      let blockIter = LeveldbTable.blockReader(cast[pointer](addr self), a0, iiter.value())
      blockIter.seek(a1)
      if blockIter.valid():
        a3(a2, blockIter.key(), blockIter.value())
      result = blockIter.status()
      blockIter.destruct()
  if not result.failed:
    result = iiter.status()
  iiter.destruct()

proc approximateOffsetOf(self: LeveldbTable, a0: LeveldbSlice): uint64 {.impl: "leveldbtable_approximateOffsetOf".} =
  let rep = self.rep
  let indexIter = rep.indexBlock[].newIterator(rep.options.comparator)
  indexIter.seek(a0)
  if indexIter.valid():
    var handle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
    var input = indexIter.value()
    let s = handle.decodeFrom(addr input)
    if not s.failed:
      result = handle.offset
    else:

      result = rep.metaindexHandle.offset
  else:

    result = rep.metaindexHandle.offset
  indexIter.destruct()
