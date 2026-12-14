import api

const nbKey = "BlockTickingQueue"

proc pushHeap(c: var seq[BlockTickingQueueBlockTick], top: int, start: int, value: BlockTickingQueueBlockTick) =
  var hole = start
  var parent = (hole - 1) div 2
  while hole > top and c[parent] > value:
    c[hole] = c[parent]
    hole = parent
    parent = (hole - 1) div 2
  c[hole] = value

proc emplace(q: var BlockTickingQueueTickDataSet, t: BlockTickingQueueBlockTick) =
  q.c.add t
  pushHeap(q.c, 0, q.c.len - 1, t)

proc pop(q: var BlockTickingQueueTickDataSet) =
  let n = q.c.len
  if n > 1:
    let value = q.c[n - 1]
    q.c[n - 1] = q.c[0]
    let len = n - 1
    var hole = 0
    var second = 0
    while second < (len - 1) div 2:
      second = 2 * (second + 1)
      if q.c[second] > q.c[second - 1]:
        dec second
      q.c[hole] = q.c[second]
      hole = second
    if (len and 1) == 0 and second == (len - 2) div 2:
      second = 2 * (second + 1)
      q.c[hole] = q.c[second - 1]
      hole = second - 1
    pushHeap(q.c, 0, hole, value)
  q.c.setLen(n - 1)

proc mkBlockTick(pos: BlockPos, id: BlockID, tick: Tick, priority: int32): BlockTickingQueueBlockTick =
  result.isRemoved = false
  construct(result.data, pos, id, tick, priority)

proc setOwningChunk(self: var BlockTickingQueue, chunk: LevelChunk) {.impl: "blocktickingqueue_setOwningChunk".} =
  self.owningChunk = chunk

proc add(self: var BlockTickingQueue, region: BlockSource, pos: BlockPos, id: BlockID, delay: int32, priority: int32) {.impl: "blocktickingqueue_add".} =
  self.add(region, pos, id, delay, priority, true)

proc add(self: var BlockTickingQueue, region: BlockSource, pos: BlockPos, id: BlockID, delay: int32, priority: int32, checkDuplicates: bool) {.impl: "blocktickingqueue_addV2".} =
  var r = 8'i32
  if delay >= 0:
    r = int32(ord(checkDuplicates)) shl 3
  if region.hasChunksAt(BlockPos(x: pos.x - r, y: pos.y - r, z: pos.z - r), BlockPos(x: pos.x + r, y: pos.y + r, z: pos.z + r)):
    if delay < 0:
      let cur = region.getBlockID(pos).value
      if cur != 0 and cur == id.value:
        Block.mBlocks[cur].tick(region, pos, self.random)
    else:
      let t = self.currentTick.t + cast[uint64](int64(delay))
      self.nextTickQueue.emplace(mkBlockTick(pos, id, Tick(t: t), priority))
      if self.owningChunk != nil:
        self.owningChunk.onTickingQueueChanged()

proc remove(self: var BlockTickingQueue, pos: BlockPos, id: BlockID) {.impl: "blocktickingqueue_remove".} =
  var changed = false
  var i = self.nextTickQueue.c.len - 1
  while i >= 0:
    let d = self.nextTickQueue.c[i].data
    if d.pos.x == pos.x and d.pos.y == pos.y and d.pos.z == pos.z and d.blockId.value == id.value:
      changed = changed or not self.nextTickQueue.c[i].isRemoved
      self.nextTickQueue.c[i].isRemoved = true
    dec i
  if changed and self.owningChunk != nil:
    self.owningChunk.onTickingQueueChanged()

proc tickPendingTicks(self: var BlockTickingQueue, region: BlockSource, until: Tick, max: int32, instaTick: bool): bool {.impl: "blocktickingqueue_tickPendingTicks".} =
  self.instaTick = instaTick
  var n = int32(self.nextTickQueue.c.len)
  if max < n:
    n = max
  self.currentTick = until
  var processed = 0'i32
  if n > 0 and self.nextTickQueue.c.len != 0:
    while true:
      let top = self.nextTickQueue.c[0]
      if not top.isRemoved:
        if until.t < top.data.tick.t:
          break
        inc processed
        self.nextTickQueue.pop()
        self.activeTickQueue.emplace(top)
      else:
        self.nextTickQueue.pop()
      if n <= processed or self.nextTickQueue.c.len == 0:
        break
  while self.activeTickQueue.c.len != 0:
    let bt = self.activeTickQueue.c[0]
    let p = bt.data.pos
    if not region.hasChunksAt(BlockPos(x: p.x - 8, y: p.y - 8, z: p.z - 8), BlockPos(x: p.x + 8, y: p.y + 8, z: p.z + 8)):
      if region.hasChunksAt(p, p):
        self.nextTickQueue.emplace(mkBlockTick(p, bt.data.blockId, self.currentTick, bt.data.priorityOffset))
        if self.owningChunk != nil:
          self.owningChunk.onTickingQueueChanged()
    else:
      let cur = region.getBlockID(p).value
      if cur != 0 and cur == bt.data.blockId.value:
        Block.mBlocks[cur].tick(region, p, self.random)
    self.activeTickQueue.pop()
  self.instaTick = false
  if processed > 0 and self.owningChunk != nil:
    self.owningChunk.onTickingQueueChanged()
  processed > 0

proc tickAllPendingTicks(self: var BlockTickingQueue, region: BlockSource) {.impl: "blocktickingqueue_tickAllPendingTicks".} =
  while self.nextTickQueue.c.len != 0:
    discard self.tickPendingTicks(region, Tick.MAX, 0x7fffffff, true)

proc isInstaticking(self: BlockTickingQueue): bool {.impl: "blocktickingqueue_isInstaticking".} =
  self.instaTick

proc isEmpty(self: BlockTickingQueue): bool {.impl: "blocktickingqueue_isEmpty".} =
  self.nextTickQueue.c.len == 0

proc hasTickInCurrentTick(self: BlockTickingQueue, pos: BlockPos, id: BlockID): bool {.impl: "blocktickingqueue_hasTickInCurrentTick".} =
  for t in self.activeTickQueue.c:
    if not t.isRemoved and t.data.pos.x == pos.x and t.data.pos.y == pos.y and t.data.pos.z == pos.z:
      return true
  false

proc hasTickNextTick(self: BlockTickingQueue, pos: BlockPos, id: BlockID): bool {.impl: "blocktickingqueue_hasTickNextTick".} =
  for t in self.nextTickQueue.c:
    if not t.isRemoved and t.data.pos.x == pos.x and t.data.pos.y == pos.y and t.data.pos.z == pos.z:
      return true
  false

proc load(self: var BlockTickingQueue, tag: CompoundTag) {.impl: "blocktickingqueue_load".} =
  let list = tag.getList("tickList")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      let c = CompoundTag(list.get(i))
      let x = c.getInt("x")
      let y = c.getInt("y")
      let z = c.getInt("z")
      let id = BlockID(value: c.getByte("tileID"))
      let t = Tick(t: cast[uint64](c.getInt64("time")))
      self.nextTickQueue.emplace(mkBlockTick(BlockPos(x: x, y: y, z: z), id, t, 0))
      inc i

proc save(self: BlockTickingQueue, tag: CompoundTag) {.impl: "blocktickingqueue_save".} =
  let list = newListTag()
  self.saveQueue(list, self.nextTickQueue)
  self.saveQueue(list, self.activeTickQueue)
  tag.put("tickList", list)

proc saveQueue(self: BlockTickingQueue, list: ListTag, queue: BlockTickingQueueTickDataSet) {.impl: "blocktickingqueue_saveQueue".} =
  for t in queue.c:
    if not t.isRemoved:
      let c = newCompoundTag()
      c.putInt("x", t.data.pos.x)
      c.putInt("y", t.data.pos.y)
      c.putInt("z", t.data.pos.z)
      c.putByte("tileID", t.data.blockId.value)
      c.putInt64("time", cast[int64](t.data.tick.t))
      list.add(c)

proc construct(self: var BlockTickingQueueBlockTick, pos: BlockPos, id: BlockID, tick: Tick, priority: int32) {.impl: "blocktickingqueue_construct".} =
  self.isRemoved = false
  construct(self.data, pos, id, tick, priority)

proc `==`(self: BlockTickingQueueBlockTick, other: BlockTickingQueueBlockTick): bool {.impl: "blocktickingqueue_operator".} =
  if self.isRemoved == other.isRemoved:
    self.data == other.data
  else:
    false

proc `<`(self: BlockTickingQueueBlockTick, other: BlockTickingQueueBlockTick): bool {.impl: "blocktickingqueue_operatorV2".} =
  self.data < other.data

proc `>`(self: BlockTickingQueueBlockTick, other: BlockTickingQueueBlockTick): bool {.impl: "blocktickingqueue_operatorV3".} =
  self.data > other.data
