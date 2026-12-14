import api

proc findGreaterOrEqual(self: LeveldbSkipList[cstring, LeveldbMemTableKeyComparator], key: cstring, prev: ptr UncheckedArray[ptr LeveldbSkipListNode[cstring, LeveldbMemTableKeyComparator]]): ptr LeveldbSkipListNode[cstring, LeveldbMemTableKeyComparator] {.impl: "leveldbskiplist_findGreaterOrEqual".} =
  findGreaterOrEqual[cstring, LeveldbMemTableKeyComparator](self, key, prev)

proc randomHeight(self: var LeveldbSkipList[cstring, LeveldbMemTableKeyComparator]): int32 {.impl: "leveldbskiplist_randomHeight".} =
  randomHeight[cstring, LeveldbMemTableKeyComparator](self)
