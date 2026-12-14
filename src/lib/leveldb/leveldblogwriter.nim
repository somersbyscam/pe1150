import api
import statushelpers

const
  kBlockSize = 32768
  kHeaderSize = 7

proc initTypeCrc(typeCrc: var array[5, uint32]) =
  for i in 0 .. 4:
    var t = char(i)
    typeCrc[i] = LeveldbCrc32c.extend(0, cast[LeveldbBuf](addr t), 1)

proc construct(self: var LeveldbLogWriter, dest: LeveldbWritableFile) {.impl: "leveldblogwriter_construct".} =
  self.dest = dest
  self.blockOffset = 0
  initTypeCrc(self.typeCrc)

proc construct(self: var LeveldbLogWriter, dest: LeveldbWritableFile, destLength: uint64) {.impl: "leveldblogwriter_constructV2".} =
  self.dest = dest
  self.blockOffset = int32(destLength mod kBlockSize)
  initTypeCrc(self.typeCrc)

proc destruct(self: var LeveldbLogWriter) {.impl: "leveldblogwriter_destruct".} = discard

proc addRecord(self: var LeveldbLogWriter, slice: LeveldbSlice): LevelDbStatus {.impl: "leveldblogwriter_addRecord".} =
  var p = slice.data
  var left = slice.size

  var s: LevelDbStatus
  var begin = true
  var zeros: array[6, char]
  while true:
    let leftover = kBlockSize - self.blockOffset
    if leftover < kHeaderSize:

      if leftover > 0:

        discard self.dest.append(ldbSlice(cast[LeveldbBuf](addr zeros[0]), uint32(leftover)))
      self.blockOffset = 0
    let avail = uint32(kBlockSize - self.blockOffset - kHeaderSize)
    let fragmentLength = if left < avail: left else: avail
    let isEnd = left == fragmentLength
    var t: int32
    if begin and isEnd:
      t = 1
    elif begin:
      t = 2
    elif isEnd:
      t = 4
    else:
      t = 3
    s = self.emitPhysicalRecord(LeveldbLogRecordType(t), p, fragmentLength)
    p = ldbAt(p, fragmentLength)
    left -= fragmentLength
    begin = false
    if not (s.ok and left > 0):
      break
  s

proc emitPhysicalRecord(self: var LeveldbLogWriter, t: LeveldbLogRecordType, p: LeveldbBuf, n: uint32): LevelDbStatus {.impl: "leveldblogwriter_emitPhysicalRecord".} =
  var buf: array[kHeaderSize, char]
  buf[4] = char(n and 0xff)
  buf[5] = char((n shr 8) and 0xff)
  buf[6] = char(int32(t))

  var crc = LeveldbCrc32c.extend(self.typeCrc[int32(t)], p, n)
  crc = ((crc shr 15) or (crc shl 17)) + 0xa282ead8'u32
  Leveldb.encodeFixed32(cast[LeveldbBuf](addr buf[0]), crc)

  var s = self.dest.append(ldbSlice(cast[LeveldbBuf](addr buf[0]), kHeaderSize))
  if s.ok:
    s = self.dest.append(ldbSlice(p, n))
    if s.ok:
      s = self.dest.flush()
  self.blockOffset += int32(kHeaderSize + n)
  s
