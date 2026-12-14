import api
import statushelpers

proc lengthPrefixedSlice(data: LeveldbBuf): LeveldbSlice =
  var len: uint32
  let p = getVarint32Ptr(data, ldbAt(data, 5), len)
  ldbSlice(p, len)

proc construct(self: var LeveldbMemTable, cmp: LeveldbInternalKeyComparator) {.impl: "leveldbmemtable_construct".} =
  self.comparator.comparator = LeveldbInternalKeyComparator(userComparator: cmp.userComparator)
  self.refs = 0
  construct(self.arena)
  init[cstring, LeveldbMemTableKeyComparator](self.table,
    LeveldbMemTableKeyComparator(comparator: LeveldbInternalKeyComparator(userComparator: self.comparator.comparator.userComparator)),
    addr self.arena)

proc destruct(self: var LeveldbMemTable) {.impl: "leveldbmemtable_destruct".} =
  release[cstring, LeveldbMemTableKeyComparator](self.table)
  destruct(self.arena)

proc approximateMemoryUsage(self: var LeveldbMemTable): uint32 {.impl: "leveldbmemtable_approximateMemoryUsage".} =
  self.arena.memoryUsage

proc call(self: LeveldbMemTableKeyComparator, aptr: cstring, bptr: cstring): int32 {.impl: "leveldbmemtable_call".} =
  let a = lengthPrefixedSlice(cast[LeveldbBuf](aptr))
  let b = lengthPrefixedSlice(cast[LeveldbBuf](bptr))
  self.comparator.compare(a, b)

proc newIterator(self: var LeveldbMemTable): LeveldbIterator {.impl: "leveldbmemtable_newIterator".} =
  let it = LeveldbMemTableIterator()
  construct(LeveldbIterator(it))
  it.iter.list = addr self.table
  it.iter.node = nil
  it

proc add(self: var LeveldbMemTable, s: uint64, t: LeveldbValueType, key: LeveldbSlice, value: LeveldbSlice) {.impl: "leveldbmemtable_add".} =
  let keySize = key.size
  let valSize = value.size
  let internalKeySize = keySize + 8
  let encodedLen = uint32(Leveldb.varintLength(uint64(internalKeySize))) + internalKeySize +
    uint32(Leveldb.varintLength(uint64(valSize))) + valSize
  let buf = self.arena.allocate(encodedLen)
  var p = Leveldb.encodeVarint32(buf, internalKeySize)
  if keySize != 0:
    copyMem(p, key.data, int(keySize))
  p = ldbAt(p, keySize)
  Leveldb.encodeFixed64(p, ldbPackSequenceAndType(s, t))
  p = ldbAt(p, 8)
  p = Leveldb.encodeVarint32(p, valSize)
  if valSize != 0:
    copyMem(p, value.data, int(valSize))
  insert[cstring, LeveldbMemTableKeyComparator](self.table, cast[cstring](buf))

proc get(self: var LeveldbMemTable, key: LeveldbLookupKey, value: ptr string, s: ptr LevelDbStatus): bool {.impl: "leveldbmemtable_get".} =
  let memkey = ldbMemtableKey(key)
  let node = self.table.findGreaterOrEqual(cast[cstring](memkey.data), nil)
  if node != nil:

    let entry = cast[LeveldbBuf](node.key)
    var keyLength: uint32
    let keyPtr = getVarint32Ptr(entry, ldbAt(entry, 5), keyLength)
    if self.comparator.comparator.userComparator.compare(ldbSlice(keyPtr, keyLength - 8), ldbUserKey(key)) == 0:

      let tag = ldbDecodeFixed64(ldbAt(keyPtr, keyLength - 8))
      case uint8(tag and 0xff)
      of 1:
        if value != nil:
          let v = lengthPrefixedSlice(ldbAt(keyPtr, keyLength))
          value[].assign(v.data, v.size)
        return true
      of 0:
        s[] = statusNotFound(LeveldbSlice())
        return true
      else:
        discard
  false
