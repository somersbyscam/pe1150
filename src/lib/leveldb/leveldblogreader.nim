import api
import statushelpers

const
  kBlockSize = 32768'u32
  kHeaderSize = 7'u32
  kEof = 5'u32
  kBadRecord = 6'u32

proc destruct(self: LeveldbLogReaderReporter) {.impl: "leveldblogreader_destruct".} = discard

proc construct(self: var LeveldbLogReader, file: LeveldbSequentialFile, reporter: LeveldbLogReaderReporter, checksum: bool, initialOffset: uint64) {.impl: "leveldblogreader_construct".} =
  self.file = file
  self.reporter = reporter
  self.checksum = checksum
  self.backingStore = cast[ptr char](alloc(int(kBlockSize)))
  self.buffer = LeveldbSlice()
  self.eof = false
  self.lastRecordOffsetField = 0
  self.endOfBufferOffset = 0
  self.initialOffset = initialOffset
  self.resyncing = initialOffset > 0

proc destruct(self: var LeveldbLogReader) {.impl: "leveldblogreader_destructV2".} =
  if self.backingStore != nil:
    dealloc(self.backingStore)

proc skipToInitialBlock(self: var LeveldbLogReader): bool {.impl: "leveldblogreader_skipToInitialBlock".} =
  var offsetInBlock = uint32(self.initialOffset mod kBlockSize)
  var blockStartLocation = self.initialOffset - offsetInBlock

  if offsetInBlock > kBlockSize - 6:
    offsetInBlock = 0
    blockStartLocation += kBlockSize
  self.endOfBufferOffset = blockStartLocation

  if blockStartLocation > 0:
    let skipStatus = self.file.skip(blockStartLocation)
    if not skipStatus.ok:

      self.reportDrop(cast[uint64](int64(cast[int32](uint32(blockStartLocation and 0xffffffff'u64)))), skipStatus)
      return false
  true

proc reportDrop(self: var LeveldbLogReader, bytes: uint64, reason: LevelDbStatus) {.impl: "leveldblogreader_reportDrop".} =
  if self.reporter != nil and
      self.endOfBufferOffset - uint64(self.buffer.size) - bytes >= self.initialOffset:
    self.reporter.corruption(uint32(bytes and 0xffffffff'u64), reason)

proc readRecord(self: var LeveldbLogReader, record: ptr LeveldbSlice, scratch: ptr string): bool {.impl: "leveldblogreader_readRecord".} =
  if self.lastRecordOffsetField < self.initialOffset:
    if not self.skipToInitialBlock():
      return false
  scratch[].setLen(0)
  record[] = LeveldbSlice()
  var inFragmentedRecord = false

  var prospectiveRecordOffset = 0'u64
  var fragment = LeveldbSlice()
  while true:
    let recordType = self.readPhysicalRecord(addr fragment)

    let physicalRecordOffset = self.endOfBufferOffset - uint64(self.buffer.size) - uint64(kHeaderSize) - uint64(fragment.size)
    if self.resyncing:
      if recordType == 3:
        continue
      elif recordType == 4:
        self.resyncing = false
        continue
      else:
        self.resyncing = false
    case recordType
    of 1:
      if inFragmentedRecord:

        if scratch[].len == 0:
          inFragmentedRecord = false
        else:
          self.reportCorruption(uint64(scratch[].len), "partial record without end(1)")
      prospectiveRecordOffset = physicalRecordOffset
      scratch[].setLen(0)
      record[] = fragment
      self.lastRecordOffsetField = prospectiveRecordOffset
      return true
    of 2:
      if inFragmentedRecord:
        if scratch[].len == 0:
          inFragmentedRecord = false
        else:
          self.reportCorruption(uint64(scratch[].len), "partial record without end(2)")
      prospectiveRecordOffset = physicalRecordOffset
      scratch[].assign(fragment.data, fragment.size)
      inFragmentedRecord = true
    of 3:
      if not inFragmentedRecord:
        self.reportCorruption(uint64(fragment.size), "missing start of fragmented record(1)")
      else:
        ldbAppend(scratch, fragment.data, fragment.size)
    of 4:
      if not inFragmentedRecord:
        self.reportCorruption(uint64(fragment.size), "missing start of fragmented record(2)")
      else:
        ldbAppend(scratch, fragment.data, fragment.size)
        record[] = ldbSlice(scratch[])
        self.lastRecordOffsetField = prospectiveRecordOffset
        return true
    of kEof:
      if inFragmentedRecord:

        scratch[].setLen(0)
      return false
    of kBadRecord:
      if inFragmentedRecord:
        self.reportCorruption(uint64(scratch[].len), "error in middle of record")
        inFragmentedRecord = false
        scratch[].setLen(0)
    else:
      var buf = Util.format("unknown record type %u", [fmtArg(recordType)])
      if buf.len > 39:
        buf.setLen(39)
      self.reportCorruption(uint64(fragment.size) + uint64(if inFragmentedRecord: scratch[].len else: 0), cstring(buf))
      inFragmentedRecord = false
      scratch[].setLen(0)
  false

proc readPhysicalRecord(self: var LeveldbLogReader, res: ptr LeveldbSlice): uint32 {.impl: "leveldblogreader_readPhysicalRecord".} =
  while true:
    if self.buffer.size < kHeaderSize:
      if not self.eof:

        self.buffer = LeveldbSlice()
        let status = self.file.read(kBlockSize, addr self.buffer, self.backingStore)
        self.endOfBufferOffset += uint64(self.buffer.size)
        if not status.ok:
          self.buffer = LeveldbSlice()
          self.reportDrop(uint64(kBlockSize), status)
          self.eof = true
          return kEof
        elif self.buffer.size < kBlockSize:
          self.eof = true
        continue
      else:

        self.buffer = LeveldbSlice()
        return kEof

    let header = self.buffer.data
    let a = uint32(header[4])
    let b = uint32(header[5])
    let t = cast[uint32](int32(cast[int8](header[6])))
    let length = a or (b shl 8)
    if kHeaderSize + length > self.buffer.size:
      let dropSize = self.buffer.size
      self.buffer = LeveldbSlice()
      if not self.eof:
        self.reportCorruption(uint64(dropSize), "bad record length")
        return kBadRecord

      return kEof
    if t == 0 and length == 0:

      self.buffer = LeveldbSlice()
      return kBadRecord

    if self.checksum:
      let masked = ldbDecodeFixed32(header)
      let rot = masked - 0xa282ead8'u32
      let expectedCrc = (rot shr 17) or (rot shl 15)
      let actualCrc = LeveldbCrc32c.extend(0, ldbAt(header, 6), 1 + length)
      if actualCrc != expectedCrc:

        let dropSize = self.buffer.size
        self.buffer = LeveldbSlice()
        self.reportCorruption(uint64(dropSize), "checksum mismatch")
        return kBadRecord
    ldbRemovePrefix(self.buffer, kHeaderSize + length)

    if self.endOfBufferOffset - uint64(self.buffer.size) - uint64(kHeaderSize) - uint64(length) < self.initialOffset:
      res[] = LeveldbSlice()
      return kBadRecord
    res[] = ldbSlice(ldbAt(header, kHeaderSize), length)
    return t

proc reportCorruption(self: var LeveldbLogReader, bytes: uint64, reason: cstring) {.impl: "leveldblogreader_reportCorruption".} =
  self.reportDrop(bytes, statusCorruption(ldbSlice(cast[LeveldbBuf](reason), uint32(reason.len))))

proc lastRecordOffset(self: var LeveldbLogReader): uint64 {.impl: "leveldblogreader_lastRecordOffset".} =
  self.lastRecordOffsetField
