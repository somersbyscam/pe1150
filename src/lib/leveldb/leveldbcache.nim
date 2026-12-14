import api

proc destruct(self: LeveldbCache) {.impl: "leveldbcache_destruct".} =
  discard

proc newLRUCache(T: typedesc[Leveldb], a0: uint32): LeveldbCache {.impl: "leveldbcache_newLRUCache".} =
  let c = LeveldbShardedLRUCache()
  for s in 0 ..< 16:
    construct(c.shard[s].mutex)
    c.shard[s].usage = 0
    c.shard[s].table.elems = 0
    c.shard[s].table.length = 4
    c.shard[s].table.list = cast[ptr UncheckedArray[ptr LeveldbLRUHandle]](alloc0(4 * sizeof(pointer)))
    c.shard[s].lru.next = addr c.shard[s].lru
    c.shard[s].lru.prev = addr c.shard[s].lru
  construct(c.idMutex)
  c.lastId = 0
  let perShard = (a0 + 15) shr 4
  for s in 0 ..< 16:
    c.shard[s].capacity = perShard
  c

proc prune(self: LeveldbCache) {.impl: "leveldbcache_prune".} =
  discard
