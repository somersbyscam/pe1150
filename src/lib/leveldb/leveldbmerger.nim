import api

proc newMergingIterator(T: typedesc[Leveldb], a0: LeveldbComparator, a1: ptr UncheckedArray[LeveldbIterator], a2: int32): LeveldbIterator {.impl: "leveldbmerger_newMergingIterator".} =
  if a2 == 1:
    return a1[0]
  if a2 == 0:
    return Leveldb.newEmptyIterator()
  let it = LeveldbMergingIterator(comparator: a0, n: a2, current: nil, direction: 0)
  it.construct()
  it.children = newSeq[LeveldbIteratorWrapper](int(a2))
  for i in 0 ..< int(a2):
    ldbWrapSet(addr it.children[i], a1[i])
  it
