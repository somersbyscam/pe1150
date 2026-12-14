import api

proc lruKey(e: ptr LeveldbLRUHandle): LeveldbSlice =
  if e.next == e:
    return cast[ptr LeveldbSlice](e.value)[]
  LeveldbSlice(data: cast[LeveldbBuf](addr e.keyData[0]), size: e.keyLength)

proc tableFindPointer(t: var LeveldbHandleTable, key: LeveldbSlice, hash: uint32): ptr ptr LeveldbLRUHandle =
  var p = addr t.list[int(hash and (t.length - 1))]
  while p[] != nil and (p[].hash != hash or not ldbEquals(key, lruKey(p[]))):
    p = addr p[].nextHash
  p

proc tableResize(t: var LeveldbHandleTable) =
  var newLength = 4'u32
  while newLength < t.elems:
    newLength *= 2
  let newList = cast[ptr UncheckedArray[ptr LeveldbLRUHandle]](alloc0(int(newLength) * sizeof(pointer)))
  for i in 0'u32 ..< t.length:
    var h = t.list[int(i)]
    while h != nil:
      let next = h.nextHash
      let hash = h.hash
      let p = addr newList[int(hash and (newLength - 1))]
      h.nextHash = p[]
      p[] = h
      h = next
  if t.list != nil:
    dealloc(t.list)
  t.list = newList
  t.length = newLength

proc tableInsert(t: var LeveldbHandleTable, h: ptr LeveldbLRUHandle): ptr LeveldbLRUHandle =
  let p = tableFindPointer(t, lruKey(h), h.hash)
  let old = p[]
  h.nextHash = if old == nil: nil else: old.nextHash
  p[] = h
  if old == nil:
    inc t.elems
    if t.elems > t.length:

      tableResize(t)
  old

proc tableRemove(t: var LeveldbHandleTable, key: LeveldbSlice, hash: uint32): ptr LeveldbLRUHandle =
  let p = tableFindPointer(t, key, hash)
  result = p[]
  if result != nil:
    p[] = result.nextHash
    dec t.elems

proc lruRemove(e: ptr LeveldbLRUHandle) =
  e.next.prev = e.prev
  e.prev.next = e.next

proc lruAppend(c: var LeveldbLRUCache, e: ptr LeveldbLRUHandle) =
  e.next = addr c.lru
  e.prev = c.lru.prev
  e.prev.next = e
  e.next.prev = e

proc lruUnref(c: var LeveldbLRUCache, e: ptr LeveldbLRUHandle) =
  dec e.refs
  if e.refs == 0:
    c.usage -= e.charge
    e.deleter(lruKey(e), e.value)
    dealloc(e)

proc lruLookup(c: var LeveldbLRUCache, key: LeveldbSlice, hash: uint32): ptr LeveldbLRUHandle =
  c.mutex.lock()
  result = tableFindPointer(c.table, key, hash)[]
  if result != nil:
    inc result.refs
    lruRemove(result)
    lruAppend(c, result)
  c.mutex.unlock()

proc lruRelease(c: var LeveldbLRUCache, h: ptr LeveldbLRUHandle) =
  c.mutex.lock()
  lruUnref(c, h)
  c.mutex.unlock()

proc lruInsert(c: var LeveldbLRUCache, key: LeveldbSlice, hash: uint32, value: pointer, charge: uint32,
               deleter: LeveldbCacheDeleter): ptr LeveldbLRUHandle =
  c.mutex.lock()
  let e = cast[ptr LeveldbLRUHandle](alloc(offsetOf(LeveldbLRUHandle, keyData) + int(key.size)))
  e.value = value
  e.deleter = deleter
  e.charge = charge
  e.keyLength = key.size
  e.hash = hash
  e.refs = 2
  if key.size != 0:
    copyMem(addr e.keyData[0], key.data, int(key.size))
  lruAppend(c, e)
  c.usage += charge
  let old = tableInsert(c.table, e)
  if old != nil:
    lruRemove(old)
    lruUnref(c, old)
  while c.usage > c.capacity and c.lru.next != addr c.lru:
    let victim = c.lru.next
    lruRemove(victim)
    discard tableRemove(c.table, lruKey(victim), victim.hash)
    lruUnref(c, victim)
  c.mutex.unlock()
  e

proc lruErase(c: var LeveldbLRUCache, key: LeveldbSlice, hash: uint32) =
  c.mutex.lock()
  let e = tableRemove(c.table, key, hash)
  if e != nil:
    lruRemove(e)
    lruUnref(c, e)
  c.mutex.unlock()

proc lruPrune(c: var LeveldbLRUCache) =
  c.mutex.lock()
  var e = c.lru.next
  while e != addr c.lru:
    let next = e.next
    if e.refs == 1:
      discard tableRemove(c.table, lruKey(e), e.hash)
      lruRemove(e)
      lruUnref(c, e)
    e = next
  c.mutex.unlock()

proc lruTotalCharge(c: var LeveldbLRUCache): uint32 =
  c.mutex.lock()
  result = c.usage
  c.mutex.unlock()

proc shardOf(hash: uint32): int =
  int(hash shr 28)

proc destruct(self: LeveldbShardedLRUCache) {.impl: "leveldbshardedlrucache_destruct".} =
  self.idMutex.destruct()
  for s in countdown(15, 0):
    var e = self.shard[s].lru.next
    while e != addr self.shard[s].lru:
      let next = e.next
      lruUnref(self.shard[s], e)
      e = next
    if self.shard[s].table.list != nil:
      dealloc(self.shard[s].table.list)
      self.shard[s].table.list = nil
    self.shard[s].mutex.destruct()

proc insert(self: LeveldbShardedLRUCache, a0: LeveldbSlice, a1: pointer, a2: uint32, a3: LeveldbCacheDeleter): ptr LeveldbCacheHandle {.impl: "leveldbshardedlrucache_insert".} =
  let hash = Leveldb.hash(a0.data, a0.size, 0)
  cast[ptr LeveldbCacheHandle](lruInsert(self.shard[shardOf(hash)], a0, hash, a1, a2, a3))

proc lookup(self: LeveldbShardedLRUCache, a0: LeveldbSlice): ptr LeveldbCacheHandle {.impl: "leveldbshardedlrucache_lookup".} =
  let hash = Leveldb.hash(a0.data, a0.size, 0)
  cast[ptr LeveldbCacheHandle](lruLookup(self.shard[shardOf(hash)], a0, hash))

proc release(self: LeveldbShardedLRUCache, a0: ptr LeveldbCacheHandle) {.impl: "leveldbshardedlrucache_release".} =
  let h = cast[ptr LeveldbLRUHandle](a0)
  lruRelease(self.shard[shardOf(h.hash)], h)

proc value(self: LeveldbShardedLRUCache, a0: ptr LeveldbCacheHandle): pointer {.impl: "leveldbshardedlrucache_value".} =
  cast[ptr LeveldbLRUHandle](a0).value

proc erase(self: LeveldbShardedLRUCache, a0: LeveldbSlice) {.impl: "leveldbshardedlrucache_erase".} =
  let hash = Leveldb.hash(a0.data, a0.size, 0)
  lruErase(self.shard[shardOf(hash)], a0, hash)

proc newId(self: LeveldbShardedLRUCache): uint64 {.impl: "leveldbshardedlrucache_newId".} =
  self.idMutex.lock()
  inc self.lastId
  result = self.lastId
  self.idMutex.unlock()

proc prune(self: LeveldbShardedLRUCache) {.impl: "leveldbshardedlrucache_prune".} =
  for s in 0 ..< 16:
    lruPrune(self.shard[s])

proc totalCharge(self: LeveldbShardedLRUCache): uint32 {.impl: "leveldbshardedlrucache_totalCharge".} =
  var total = 0'u32
  for s in 0 ..< 16:
    total += lruTotalCharge(self.shard[s])
  total
