import api

proc findSmallest(self: LeveldbMergingIterator) =
  var smallest: ptr LeveldbIteratorWrapper = nil
  for i in 0 ..< int(self.n):
    let child = addr self.children[i]
    if child.valid:
      if smallest == nil:
        smallest = child
      elif self.comparator.compare(child.keyVal, smallest.keyVal) < 0:
        smallest = child
  self.current = smallest

proc findLargest(self: LeveldbMergingIterator) =
  var largest: ptr LeveldbIteratorWrapper = nil
  for i in countdown(int(self.n) - 1, 0):
    let child = addr self.children[i]
    if child.valid:
      if largest == nil:
        largest = child
      elif self.comparator.compare(child.keyVal, largest.keyVal) > 0:
        largest = child
  self.current = largest

proc destruct(self: LeveldbMergingIterator) {.impl: "leveldbmergingiterator_destruct".} =
  for i in countdown(self.children.len - 1, 0):
    if self.children[i].iter != nil:
      self.children[i].iter.destruct()
  self.children = @[]
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbMergingIterator): bool {.impl: "leveldbmergingiterator_valid".} =
  self.current != nil

proc seekToFirst(self: LeveldbMergingIterator) {.impl: "leveldbmergingiterator_seekToFirst".} =
  for i in 0 ..< int(self.n):
    let c = addr self.children[i]
    c.iter.seekToFirst()
    ldbWrapUpdate(c)
  self.findSmallest()
  self.direction = 0

proc seekToLast(self: LeveldbMergingIterator) {.impl: "leveldbmergingiterator_seekToLast".} =
  for i in 0 ..< int(self.n):
    let c = addr self.children[i]
    c.iter.seekToLast()
    ldbWrapUpdate(c)
  self.findLargest()
  self.direction = 1

proc seek(self: LeveldbMergingIterator, a0: LeveldbSlice) {.impl: "leveldbmergingiterator_seek".} =
  for i in 0 ..< int(self.n):
    let c = addr self.children[i]
    c.iter.seek(a0)
    ldbWrapUpdate(c)
  self.findSmallest()
  self.direction = 0

proc next(self: LeveldbMergingIterator) {.impl: "leveldbmergingiterator_next".} =
  if self.direction != 0:
    for i in 0 ..< int(self.n):
      let child = addr self.children[i]
      if child != self.current:
        child.iter.seek(self.current.keyVal)
        ldbWrapUpdate(child)
        if child.valid and self.comparator.compare(self.current.keyVal, child.keyVal) == 0:
          child.iter.next()
          ldbWrapUpdate(child)
    self.direction = 0
  self.current.iter.next()
  ldbWrapUpdate(self.current)
  self.findSmallest()

proc prev(self: LeveldbMergingIterator) {.impl: "leveldbmergingiterator_prev".} =
  if self.direction != 1:
    for i in 0 ..< int(self.n):
      let child = addr self.children[i]
      if child != self.current:
        child.iter.seek(self.current.keyVal)
        ldbWrapUpdate(child)
        if child.valid:
          child.iter.prev()
        else:
          child.iter.seekToLast()
        ldbWrapUpdate(child)
    self.direction = 1
  self.current.iter.prev()
  ldbWrapUpdate(self.current)
  self.findLargest()

proc key(self: LeveldbMergingIterator): LeveldbSlice {.impl: "leveldbmergingiterator_key".} =
  self.current.keyVal

proc value(self: LeveldbMergingIterator): LeveldbSlice {.impl: "leveldbmergingiterator_value".} =
  self.current.iter.value()

proc status(self: LeveldbMergingIterator): LevelDbStatus {.impl: "leveldbmergingiterator_status".} =
  for i in 0 ..< int(self.n):
    result = self.children[i].iter.status()
    if result.failed:
      break
