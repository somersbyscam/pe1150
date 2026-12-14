import api

proc appendInternalKey(T: typedesc[Leveldb], a0: ptr string, a1: LeveldbParsedInternalKey) {.impl: "leveldbdbformat_appendInternalKey".} =
  ldbAppend(a0, a1.userKey.data, a1.userKey.size)
  Leveldb.putFixed64(a0, ldbPackSequenceAndType(a1.sequence, a1.kind))
