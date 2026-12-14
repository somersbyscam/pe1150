import api

proc saveError(self: LeveldbTwoLevelIterator, s: LevelDbStatus) =
  if not self.statusVal.failed and s.failed:
    self.statusVal = s

proc newTwoLevelIterator(T: typedesc[Leveldb], a0: LeveldbIterator, a1: LeveldbBlockFunction, a2: pointer, a3: LeveldbReadOptions): LeveldbIterator {.impl: "leveldbtwoleveliterator_newTwoLevelIterator".} =
  let it = LeveldbTwoLevelIterator(blockFunction: a1, arg: a2, options: a3)
  it.construct()
  ldbWrapSet(addr it.indexIter, a0)
  it

proc destruct(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_destruct".} =
  if self.dataIter.iter != nil:
    self.dataIter.iter.destruct()
  if self.indexIter.iter != nil:
    self.indexIter.iter.destruct()
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbTwoLevelIterator): bool {.impl: "leveldbtwoleveliterator_valid".} =
  self.dataIter.valid

proc seekToFirst(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_seekToFirst".} =
  self.indexIter.iter.seekToFirst()
  ldbWrapUpdate(addr self.indexIter)
  self.initDataBlock()
  if self.dataIter.iter != nil:
    self.dataIter.iter.seekToFirst()
    ldbWrapUpdate(addr self.dataIter)
  self.skipEmptyDataBlocksForward()

proc seekToLast(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_seekToLast".} =
  self.indexIter.iter.seekToLast()
  ldbWrapUpdate(addr self.indexIter)
  self.initDataBlock()
  if self.dataIter.iter != nil:
    self.dataIter.iter.seekToLast()
    ldbWrapUpdate(addr self.dataIter)
  self.skipEmptyDataBlocksBackward()

proc seek(self: LeveldbTwoLevelIterator, a0: LeveldbSlice) {.impl: "leveldbtwoleveliterator_seek".} =
  self.indexIter.iter.seek(a0)
  ldbWrapUpdate(addr self.indexIter)
  self.initDataBlock()
  if self.dataIter.iter != nil:
    self.dataIter.iter.seek(a0)
    ldbWrapUpdate(addr self.dataIter)
  self.skipEmptyDataBlocksForward()

proc next(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_next".} =
  self.dataIter.iter.next()
  ldbWrapUpdate(addr self.dataIter)
  self.skipEmptyDataBlocksForward()

proc prev(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_prev".} =
  self.dataIter.iter.prev()
  ldbWrapUpdate(addr self.dataIter)
  self.skipEmptyDataBlocksBackward()

proc key(self: LeveldbTwoLevelIterator): LeveldbSlice {.impl: "leveldbtwoleveliterator_key".} =
  self.dataIter.keyVal

proc value(self: LeveldbTwoLevelIterator): LeveldbSlice {.impl: "leveldbtwoleveliterator_value".} =
  self.dataIter.iter.value()

proc status(self: LeveldbTwoLevelIterator): LevelDbStatus {.impl: "leveldbtwoleveliterator_status".} =
  let indexStatus = self.indexIter.iter.status()
  if indexStatus.failed:
    return indexStatus
  if self.dataIter.iter != nil:
    let dataStatus = self.dataIter.iter.status()
    if dataStatus.failed:
      return dataStatus
  self.statusVal

proc initDataBlock(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_initDataBlock".} =
  if not self.indexIter.valid:
    self.setDataIterator(nil)
  else:
    let handle = self.indexIter.iter.value()
    if self.dataIter.iter != nil and ldbCompare(handle, ldbSlice(self.dataBlockHandle)) == 0:
      discard
    else:
      let iter = self.blockFunction(self.arg, self.options, handle)
      self.dataBlockHandle.setLen(0)
      ldbAppend(addr self.dataBlockHandle, handle.data, handle.size)
      self.setDataIterator(iter)

proc skipEmptyDataBlocksForward(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_skipEmptyDataBlocksForward".} =
  while self.dataIter.iter == nil or not self.dataIter.valid:

    if not self.indexIter.valid:
      self.setDataIterator(nil)
      return
    self.indexIter.iter.next()
    ldbWrapUpdate(addr self.indexIter)
    self.initDataBlock()
    if self.dataIter.iter != nil:
      self.dataIter.iter.seekToFirst()
      ldbWrapUpdate(addr self.dataIter)

proc setDataIterator(self: LeveldbTwoLevelIterator, a0: LeveldbIterator) {.impl: "leveldbtwoleveliterator_setDataIterator".} =
  if self.dataIter.iter != nil:
    self.saveError(self.dataIter.iter.status())
  ldbWrapSet(addr self.dataIter, a0)

proc skipEmptyDataBlocksBackward(self: LeveldbTwoLevelIterator) {.impl: "leveldbtwoleveliterator_skipEmptyDataBlocksBackward".} =
  while self.dataIter.iter == nil or not self.dataIter.valid:

    if not self.indexIter.valid:
      self.setDataIterator(nil)
      return
    self.indexIter.iter.prev()
    ldbWrapUpdate(addr self.indexIter)
    self.initDataBlock()
    if self.dataIter.iter != nil:
      self.dataIter.iter.seekToLast()
      ldbWrapUpdate(addr self.dataIter)
