import api

proc construct(self: var LeveldbTableBuilder, a0: LeveldbOptions, a1: LeveldbWritableFile) {.impl: "leveldbtablebuilder_construct".} =
  let r = LeveldbTableBuilderRep()
  r.options = a0
  r.indexBlockOptions = a0
  r.file = a1
  r.offset = 0
  r.dataBlock.construct(addr r.options)
  r.indexBlock.construct(addr r.indexBlockOptions)
  r.numEntries = 0
  r.closed = false
  if a0.filterPolicy != nil:
    r.filterBlock = create(LeveldbFilterBlockBuilder)
    r.filterBlock[].construct(a0.filterPolicy)
  r.pendingIndexEntry = false
  r.pendingHandle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
  r.indexBlockOptions.blockRestartInterval = 1
  self.rep = r
  if r.filterBlock != nil:
    r.filterBlock[].startBlock(0)

proc destruct(self: var LeveldbTableBuilder) {.impl: "leveldbtablebuilder_destruct".} =
  let r = self.rep
  if r.filterBlock != nil:
    r.filterBlock[].destruct()
    dealloc(r.filterBlock)
    r.filterBlock = nil
  if r != nil:
    r.destruct()
    self.rep = nil

proc destruct(self: LeveldbTableBuilderRep) {.impl: "leveldbtablebuilder_destructV2".} =
  self.compressedOutput = ""
  self.lastKey = ""
  self.dataBlock = LeveldbBlockBuilder()
  self.indexBlock = LeveldbBlockBuilder()

proc changeOptions(self: var LeveldbTableBuilder, a0: LeveldbOptions): LevelDbStatus {.impl: "leveldbtablebuilder_changeOptions".} =
  if a0.comparator != self.rep.options.comparator:
    return ldbMakeStatus(ldbStatusInvalidArgument, "changing comparator while building table")

  self.rep.options = a0
  self.rep.indexBlockOptions = a0
  self.rep.indexBlockOptions.blockRestartInterval = 1
  LevelDbStatus()

proc add(self: var LeveldbTableBuilder, a0: LeveldbSlice, a1: LeveldbSlice) {.impl: "leveldbtablebuilder_add".} =
  let r = self.rep
  if r.status.failed:
    return
  if r.pendingIndexEntry:
    r.options.comparator.findShortestSeparator(addr r.lastKey, a0)
    var handleEncoding = ""
    r.pendingHandle.encodeTo(addr handleEncoding)
    r.indexBlock.add(ldbSlice(r.lastKey), ldbSlice(handleEncoding))
    r.pendingIndexEntry = false
  if r.filterBlock != nil:
    r.filterBlock[].addKey(a0)
  r.lastKey.setLen(0)
  ldbAppend(addr r.lastKey, a0.data, a0.size)
  inc r.numEntries
  r.dataBlock.add(a0, a1)
  let estimatedBlockSize = r.dataBlock.currentSizeEstimate()
  if estimatedBlockSize >= r.options.blockSize:
    self.flush()

proc flush(self: var LeveldbTableBuilder) {.impl: "leveldbtablebuilder_flush".} =
  let r = self.rep
  if r.status.failed:
    return
  if r.dataBlock.buffer.len == 0:
    return
  self.writeBlock(addr r.dataBlock, addr r.pendingHandle)
  if not r.status.failed:
    r.pendingIndexEntry = true
    r.status = r.file.flush()
  if r.filterBlock != nil:
    r.filterBlock[].startBlock(r.offset)

proc writeBlock(self: var LeveldbTableBuilder, a0: ptr LeveldbBlockBuilder, a1: ptr LeveldbBlockHandle) {.impl: "leveldbtablebuilder_writeBlock".} =
  let r = self.rep
  let raw = a0[].finish()
  var blockContents: LeveldbSlice
  var compressor: LeveldbCompressor = r.options.compressors[0]
  if compressor != nil:

    compressor.compressImpl(cast[cstring](raw.data), raw.size, r.compressedOutput)
    compressor.inputBytes += uint64(raw.size)
    compressor.compressedBytes += uint64(r.compressedOutput.len)
    if uint32(r.compressedOutput.len) < raw.size - (raw.size div 8):
      blockContents = ldbSlice(r.compressedOutput)
    else:

      blockContents = raw
      compressor = nil
  else:
    blockContents = raw
  self.writeRawBlock(blockContents, compressor, a1)
  r.compressedOutput.setLen(0)
  a0[].reset()

proc writeRawBlock(self: var LeveldbTableBuilder, a0: LeveldbSlice, a1: LeveldbCompressor, a2: ptr LeveldbBlockHandle) {.impl: "leveldbtablebuilder_writeRawBlock".} =
  let r = self.rep
  a2.offset = r.offset
  a2.size = uint64(a0.size)
  r.status = r.file.append(a0)
  if not r.status.failed:
    var trailer: array[5, byte]
    trailer[0] = if a1 != nil: byte(a1.uniqueCompressionID) else: 0
    var crc = LeveldbCrc32c.extend(0, a0.data, a0.size)
    crc = LeveldbCrc32c.extend(crc, cast[LeveldbBuf](addr trailer[0]), 1)
    Leveldb.encodeFixed32(cast[LeveldbBuf](addr trailer[1]), ((crc shr 15) or (crc shl 17)) + 0xa282ead8'u32)
    r.status = r.file.append(LeveldbSlice(data: cast[LeveldbBuf](addr trailer[0]), size: 5))
    if not r.status.failed:
      r.offset += uint64(a0.size) + 5

proc status(self: LeveldbTableBuilder): LevelDbStatus {.impl: "leveldbtablebuilder_status".} =
  self.rep.status

proc finish(self: var LeveldbTableBuilder): LevelDbStatus {.impl: "leveldbtablebuilder_finish".} =
  let r = self.rep
  self.flush()
  r.closed = true
  var filterBlockHandle = LeveldbBlockHandle(offset: not 0'u64, size: not 0'u64)
  var metaindexBlockHandle = filterBlockHandle
  var indexBlockHandle = filterBlockHandle

  if not r.status.failed and r.filterBlock != nil:
    self.writeRawBlock(r.filterBlock[].finish(), nil, addr filterBlockHandle)

  if not r.status.failed:
    var metaIndexBlock: LeveldbBlockBuilder
    metaIndexBlock.construct(addr r.options)
    if r.filterBlock != nil:

      var key = "filter."
      key.add $r.options.filterPolicy.name()
      var handleEncoding = ""
      filterBlockHandle.encodeTo(addr handleEncoding)
      metaIndexBlock.add(ldbSlice(key), ldbSlice(handleEncoding))

    self.writeBlock(addr metaIndexBlock, addr metaindexBlockHandle)

  if not r.status.failed:
    if r.pendingIndexEntry:
      r.options.comparator.findShortSuccessor(addr r.lastKey)
      var handleEncoding = ""
      r.pendingHandle.encodeTo(addr handleEncoding)
      r.indexBlock.add(ldbSlice(r.lastKey), ldbSlice(handleEncoding))
      r.pendingIndexEntry = false
    self.writeBlock(addr r.indexBlock, addr indexBlockHandle)

  if not r.status.failed:
    let footer = LeveldbFooter(metaindexHandle: metaindexBlockHandle, indexHandle: indexBlockHandle)
    var footerEncoding = ""
    footer.encodeTo(addr footerEncoding)
    r.status = r.file.append(ldbSlice(footerEncoding))
    if not r.status.failed:
      r.offset += uint64(footerEncoding.len)
  r.status

proc abandon(self: var LeveldbTableBuilder) {.impl: "leveldbtablebuilder_abandon".} =
  self.rep.closed = true

proc numEntries(self: LeveldbTableBuilder): uint64 {.impl: "leveldbtablebuilder_numEntries".} =
  uint64(self.rep.numEntries)

proc fileSize(self: LeveldbTableBuilder): uint64 {.impl: "leveldbtablebuilder_fileSize".} =
  self.rep.offset
