import api
import statushelpers

proc count(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch): int32 {.impl: "leveldbwritebatchinternal_count".} =
  cast[int32](ldbDecodeFixed32(cast[LeveldbBuf](addr b.rep[][8])))

proc setCount(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch, n: int32) {.impl: "leveldbwritebatchinternal_setCount".} =
  Leveldb.encodeFixed32(cast[LeveldbBuf](addr b.rep[][8]), cast[uint32](n))

proc sequence(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch): uint64 {.impl: "leveldbwritebatchinternal_sequence".} =
  ldbDecodeFixed64(cast[LeveldbBuf](addr b.rep[][0]))

proc setSequence(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch, seq: uint64) {.impl: "leveldbwritebatchinternal_setSequence".} =
  Leveldb.encodeFixed64(cast[LeveldbBuf](addr b.rep[][0]), seq)

proc insertInto(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch, memtable: ptr LeveldbMemTable): LevelDbStatus {.impl: "leveldbwritebatchinternal_insertInto".} =
  let inserter = LeveldbMemTableInserter()
  inserter.sequence = LeveldbWriteBatchInternal.sequence(b)
  inserter.mem = memtable
  b[].iterate(inserter)

proc setContents(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch, contents: LeveldbSlice) {.impl: "leveldbwritebatchinternal_setContents".} =
  b.rep[].assign(contents.data, contents.size)
  b[].repGrow(contents.size)

proc append(T: typedesc[LeveldbWriteBatchInternal], dst: ptr LeveldbWriteBatch, src: ptr LeveldbWriteBatch) {.impl: "leveldbwritebatchinternal_append".} =
  LeveldbWriteBatchInternal.setCount(dst, LeveldbWriteBatchInternal.count(dst) + LeveldbWriteBatchInternal.count(src))
  let n = uint32(src.rep[].len) - 12
  if n != 0:
    ldbAppend(dst.rep, addr src.rep[][12], n)
    dst[].repGrow(uint32(dst.rep[].len))
