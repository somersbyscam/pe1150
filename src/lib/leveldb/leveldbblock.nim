import api

proc ldbDecodeEntry(p: LeveldbBuf, limit: LeveldbBuf, shared, nonShared, valueLength: ptr uint32): LeveldbBuf =
  if ldbDiff(limit, p) < 3:
    return nil
  shared[] = uint32(p[0])
  nonShared[] = uint32(p[1])
  valueLength[] = uint32(p[2])
  var q = p
  if (shared[] or nonShared[] or valueLength[]) < 128:
    q = ldbAt(q, 3)
  else:
    q = Leveldb.getVarint32PtrFallback(q, limit, shared)
    if q == nil:
      return nil
    q = Leveldb.getVarint32PtrFallback(q, limit, nonShared)
    if q == nil:
      return nil
    q = Leveldb.getVarint32PtrFallback(q, limit, valueLength)
    if q == nil:
      return nil
  if uint32(ldbDiff(limit, q)) < nonShared[] + valueLength[]:
    return nil
  q

proc construct(self: var LeveldbBlock, a0: LeveldbBlockContents) {.impl: "leveldbblock_construct".} =
  self.data = a0.data.data
  self.size = a0.data.size
  self.owned = a0.heapAllocated
  if self.size < 4:
    self.size = 0
  else:
    let maxRestartsAllowed = (self.size - 4) div 4
    let numRestarts = ldbDecodeFixed32(ldbAt(self.data, self.size - 4))
    if numRestarts > maxRestartsAllowed:
      self.size = 0
    else:
      self.restartOffset = (self.size - 4) - numRestarts * 4

proc destruct(self: var LeveldbBlock) {.impl: "leveldbblock_destruct".} =
  if self.owned and self.data != nil:
    dealloc(self.data)

proc newIterator(self: var LeveldbBlock, a0: LeveldbComparator): LeveldbIterator {.impl: "leveldbblock_newIterator".} =
  if self.size < 4:
    return Leveldb.newErrorIterator(ldbMakeStatus(ldbStatusCorruption, "bad block contents"))
  let numRestarts = ldbDecodeFixed32(ldbAt(self.data, self.size - 4))
  if numRestarts == 0:
    return Leveldb.newEmptyIterator()

  let it = LeveldbBlockIter(comparator: a0, data: self.data, restarts: self.restartOffset,
    numRestarts: numRestarts, current: self.restartOffset, restartIndex: numRestarts)
  it.valueSlice = LeveldbSlice()
  it

proc destruct(self: LeveldbBlockIter) {.impl: "leveldbblock_destructV2".} =
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbBlockIter): bool {.impl: "leveldbblock_valid".} =
  self.current < self.restarts

proc seekToFirst(self: LeveldbBlockIter) {.impl: "leveldbblock_seekToFirst".} =
  self.keyStr.setLen(0)
  self.restartIndex = 0
  let offset = ldbDecodeFixed32(ldbAt(self.data, self.restarts))
  self.valueSlice = LeveldbSlice(data: ldbAt(self.data, offset), size: 0)
  discard self.parseNextKey()

proc seekToLast(self: LeveldbBlockIter) {.impl: "leveldbblock_seekToLast".} =
  let index = self.numRestarts - 1
  self.keyStr.setLen(0)
  self.restartIndex = index
  let offset = ldbDecodeFixed32(ldbAt(self.data, self.restarts + index * 4))
  self.valueSlice = LeveldbSlice(data: ldbAt(self.data, offset), size: 0)
  while self.parseNextKey() and uint32(ldbDiff(ldbAt(self.valueSlice.data, self.valueSlice.size), self.data)) < self.restarts:
    discard

proc seek(self: LeveldbBlockIter, a0: LeveldbSlice) {.impl: "leveldbblock_seek".} =
  var left = 0'u32
  var right = self.numRestarts - 1
  while left < right:
    let mid = (left + right + 1) div 2
    let regionOffset = ldbDecodeFixed32(ldbAt(self.data, self.restarts + mid * 4))
    var shared, nonShared, valueLength: uint32
    let keyPtr = ldbDecodeEntry(ldbAt(self.data, regionOffset), ldbAt(self.data, self.restarts),
      addr shared, addr nonShared, addr valueLength)
    if keyPtr == nil or shared != 0:
      self.corruptionError()
      return
    let midKey = LeveldbSlice(data: keyPtr, size: nonShared)
    if self.comparator.compare(midKey, a0) < 0:
      left = mid
    else:
      right = mid - 1

  self.keyStr.setLen(0)
  self.restartIndex = left
  let offset = ldbDecodeFixed32(ldbAt(self.data, self.restarts + left * 4))
  self.valueSlice = LeveldbSlice(data: ldbAt(self.data, offset), size: 0)
  while true:
    if not self.parseNextKey():
      return
    if self.comparator.compare(ldbSlice(self.keyStr), a0) >= 0:
      return

proc next(self: LeveldbBlockIter) {.impl: "leveldbblock_next".} =
  discard self.parseNextKey()

proc prev(self: LeveldbBlockIter) {.impl: "leveldbblock_prev".} =
  let original = self.current
  while ldbDecodeFixed32(ldbAt(self.data, self.restarts + self.restartIndex * 4)) >= original:
    if self.restartIndex == 0:

      self.current = self.restarts
      self.restartIndex = self.numRestarts
      return
    dec self.restartIndex

  self.keyStr.setLen(0)
  let offset = ldbDecodeFixed32(ldbAt(self.data, self.restarts + self.restartIndex * 4))
  self.valueSlice = LeveldbSlice(data: ldbAt(self.data, offset), size: 0)
  while self.parseNextKey() and uint32(ldbDiff(ldbAt(self.valueSlice.data, self.valueSlice.size), self.data)) < original:
    discard

proc key(self: LeveldbBlockIter): LeveldbSlice {.impl: "leveldbblock_key".} =
  ldbSlice(self.keyStr)

proc value(self: LeveldbBlockIter): LeveldbSlice {.impl: "leveldbblock_value".} =
  self.valueSlice

proc status(self: LeveldbBlockIter): LevelDbStatus {.impl: "leveldbblock_status".} =
  self.statusVal

proc parseNextKey(self: LeveldbBlockIter): bool {.impl: "leveldbblock_parseNextKey".} =
  self.current = uint32(ldbDiff(ldbAt(self.valueSlice.data, self.valueSlice.size), self.data))
  var p = ldbAt(self.data, self.current)
  let limit = ldbAt(self.data, self.restarts)
  if not ldbLess(p, limit):

    self.current = self.restarts
    self.restartIndex = self.numRestarts
    return false
  var shared, nonShared, valueLength: uint32
  p = ldbDecodeEntry(p, limit, addr shared, addr nonShared, addr valueLength)
  if p == nil or uint32(self.keyStr.len) < shared:
    self.corruptionError()
    return false
  self.keyStr.setLen(int(shared))
  ldbAppend(addr self.keyStr, p, nonShared)
  self.valueSlice = LeveldbSlice(data: ldbAt(p, nonShared), size: valueLength)
  while self.restartIndex + 1 < self.numRestarts and
      ldbDecodeFixed32(ldbAt(self.data, self.restarts + (self.restartIndex + 1) * 4)) < self.current:
    inc self.restartIndex
  true

proc corruptionError(self: LeveldbBlockIter) {.impl: "leveldbblock_corruptionError".} =
  self.current = self.restarts
  self.restartIndex = self.numRestarts
  self.statusVal = ldbMakeStatus(ldbStatusCorruption, "bad entry in block")
  self.keyStr.setLen(0)
  self.valueSlice = LeveldbSlice()
