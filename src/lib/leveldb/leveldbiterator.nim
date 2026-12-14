import api

proc construct(self: LeveldbIterator) {.impl: "leveldbiterator_construct".} =
  self.cleanup.fn = nil
  self.cleanup.next = nil

proc destruct(self: LeveldbIterator) {.impl: "leveldbiterator_destruct".} =
  if self.cleanup.fn != nil:
    self.cleanup.fn(self.cleanup.arg1, self.cleanup.arg2)
    var node = self.cleanup.next
    while node != nil:
      node.fn(node.arg1, node.arg2)
      let next = node.next
      dealloc(node)
      node = next
    self.cleanup.next = nil

proc registerCleanup(self: LeveldbIterator, a0: LeveldbCleanupFunction, a1: pointer, a2: pointer) {.impl: "leveldbiterator_registerCleanup".} =
  var c: ptr LeveldbIteratorCleanup
  if self.cleanup.fn == nil:
    c = addr self.cleanup
  else:
    c = create(LeveldbIteratorCleanup)
    c.next = self.cleanup.next
    self.cleanup.next = c
  c.fn = a0
  c.arg1 = a1
  c.arg2 = a2

proc newEmptyIterator(T: typedesc[Leveldb]): LeveldbIterator {.impl: "leveldbiterator_newEmptyIterator".} =
  LeveldbEmptyIterator()

proc newErrorIterator(T: typedesc[Leveldb], a0: LevelDbStatus): LeveldbIterator {.impl: "leveldbiterator_newErrorIterator".} =
  LeveldbEmptyIterator(statusVal: a0)
