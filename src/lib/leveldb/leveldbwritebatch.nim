import api
import statushelpers

const kHeader = 12

proc construct(self: var LeveldbWriteBatch) {.impl: "leveldbwritebatch_construct".} =
  self.rep = ldbNew(string)
  self.repCapacity = 0
  self.clear()

proc clear(self: var LeveldbWriteBatch) {.impl: "leveldbwritebatch_clear".} =
  self.rep[].setLen(0)
  self.rep[].setLen(kHeader)
  for i in 0 ..< kHeader:
    self.rep[][i] = '\0'
  self.repGrow(kHeader)

proc destruct(self: var LeveldbWriteBatch) {.impl: "leveldbwritebatch_destruct".} =
  if self.rep != nil:
    ldbDelete(self.rep)
    self.rep = nil

proc iterate(self: LeveldbWriteBatch, handler: LeveldbWriteBatchHandler): LevelDbStatus {.impl: "leveldbwritebatch_iterate".} =
  var input = ldbSlice(self.rep[])
  if input.size < kHeader:
    return statusCorruption(ldbSlice("malformed WriteBatch (too small)"))
  ldbRemovePrefix(input, kHeader)
  var key = LeveldbSlice()
  var value = LeveldbSlice()
  var found = 0'i32
  while input.size != 0:
    inc found
    let tag = input.data[0]
    ldbRemovePrefix(input, 1)
    if tag == 1:
      if isTrue(Leveldb.getLengthPrefixedSlice(addr input, addr key)) and
          isTrue(Leveldb.getLengthPrefixedSlice(addr input, addr value)):
        handler.put(key, value)
      else:
        return statusCorruption(ldbSlice("bad WriteBatch Put"))
    elif tag == 0:
      if isTrue(Leveldb.getLengthPrefixedSlice(addr input, addr key)):
        handler.delete(key)
      else:
        return statusCorruption(ldbSlice("bad WriteBatch Delete"))
    else:
      return statusCorruption(ldbSlice("unknown WriteBatch tag"))
  if found != cast[int32](ldbDecodeFixed32(cast[LeveldbBuf](addr self.rep[][8]))):
    return statusCorruption(ldbSlice("WriteBatch has wrong count"))

proc appendRecordSlice(self: var LeveldbWriteBatch, v: LeveldbSlice) =
  let before = uint32(self.rep[].len)
  Leveldb.putLengthPrefixedSlice(self.rep, v)
  let after = uint32(self.rep[].len)
  self.repGrow(after - v.size)
  self.repGrow(after)
  discard before

proc put(self: var LeveldbWriteBatch, key: LeveldbSlice, value: LeveldbSlice) {.impl: "leveldbwritebatch_put".} =
  let count = ldbDecodeFixed32(cast[LeveldbBuf](addr self.rep[][8]))
  Leveldb.encodeFixed32(cast[LeveldbBuf](addr self.rep[][8]), count + 1)
  self.rep[].add char(1)
  self.repGrow(uint32(self.rep[].len))
  self.appendRecordSlice(key)
  self.appendRecordSlice(value)

proc delete(self: var LeveldbWriteBatch, key: LeveldbSlice) {.impl: "leveldbwritebatch_delete".} =
  let count = ldbDecodeFixed32(cast[LeveldbBuf](addr self.rep[][8]))
  Leveldb.encodeFixed32(cast[LeveldbBuf](addr self.rep[][8]), count + 1)
  self.rep[].add char(0)
  self.repGrow(uint32(self.rep[].len))
  self.appendRecordSlice(key)

proc capacity(self: LeveldbWriteBatch): uint32 {.impl: "leveldbwritebatch_capacity".} =
  if self.rep != nil: self.repCapacity else: 0'u32

proc destruct(self: LeveldbWriteBatchHandler) {.impl: "leveldbwritebatch_destructV2".} = discard
