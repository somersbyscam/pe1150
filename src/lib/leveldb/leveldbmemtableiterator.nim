import api
import statushelpers

proc lengthPrefixedSlice(data: LeveldbBuf): LeveldbSlice =
  var len: uint32
  let p = getVarint32Ptr(data, ldbAt(data, 5), len)
  ldbSlice(p, len)

proc destruct(self: LeveldbMemTableIterator) {.impl: "leveldbmemtableiterator_destruct".} =
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbMemTableIterator): bool {.impl: "leveldbmemtableiterator_valid".} =
  self.iter.node != nil

proc seekToFirst(self: LeveldbMemTableIterator) {.impl: "leveldbmemtableiterator_seekToFirst".} =
  self.iter.node = self.iter.list.head.next[0]

proc seekToLast(self: LeveldbMemTableIterator) {.impl: "leveldbmemtableiterator_seekToLast".} =
  self.iter.node = findLast[cstring, LeveldbMemTableKeyComparator](self.iter.list[])
  if self.iter.node == self.iter.list.head:
    self.iter.node = nil

proc seek(self: LeveldbMemTableIterator, k: LeveldbSlice) {.impl: "leveldbmemtableiterator_seek".} =
  self.tmp.setLen(0)
  Leveldb.putVarint32(addr self.tmp, k.size)
  ldbAppend(addr self.tmp, k.data, k.size)
  self.iter.node = self.iter.list[].findGreaterOrEqual(cstring(self.tmp), nil)

proc next(self: LeveldbMemTableIterator) {.impl: "leveldbmemtableiterator_next".} =
  self.iter.node = self.iter.node.next[0]

proc prev(self: LeveldbMemTableIterator) {.impl: "leveldbmemtableiterator_prev".} =
  self.iter.node = findLessThan[cstring, LeveldbMemTableKeyComparator](self.iter.list[], self.iter.node.key)
  if self.iter.node == self.iter.list.head:
    self.iter.node = nil

proc key(self: LeveldbMemTableIterator): LeveldbSlice {.impl: "leveldbmemtableiterator_key".} =
  lengthPrefixedSlice(cast[LeveldbBuf](self.iter.node.key))

proc value(self: LeveldbMemTableIterator): LeveldbSlice {.impl: "leveldbmemtableiterator_value".} =
  let keySlice = lengthPrefixedSlice(cast[LeveldbBuf](self.iter.node.key))
  lengthPrefixedSlice(ldbAt(keySlice.data, keySlice.size))

proc status(self: LeveldbMemTableIterator): LevelDbStatus {.impl: "leveldbmemtableiterator_status".} =
  LevelDbStatus()
