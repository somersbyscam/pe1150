import gamemath
import api

proc construct(self: var RuntimeLightingManager, dimension: Dimension) {.impl: "runtimelightingmanager_construct".} =
  self.chunks = initHashMap[ChunkPos, RuntimeLightingSubchunkList](10)
  self.dimension = dimension
  self.taskQueued = false

proc destruct(self: var RuntimeLightingManager) {.impl: "runtimelightingmanager_destruct".} =
  self.brightnessChanged = @[]
  self.processed = @[]
  self.elements = @[]
  self.chunks.clear()

proc elementLess(a, b: RuntimeLightingElement): bool =
  not (a.distance >= b.distance)

proc checkForRelightingTask(self: var RuntimeLightingManager) {.impl: "runtimelightingmanager_checkForRelightingTask".} =
  let me = addr self
  for cp, node in self.chunks.mpairs:
    let chunkPos = cp
    var center = initVec3(initBlockPos(chunkPos, 0))
    var sub = 0'u32

    while true:
      if node.lists[sub].len != 0:
        center.y = float32(float64(sub shl 4)) + 8.0'f32
        var best = 3.4028235e+38'f32
        let bestPtr = addr best
        let centerPtr = addr center
        me.dimension.getLevel().forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
          let p = player.getPos()
          let dx = centerPtr.x - p.x
          let dy = centerPtr.y - p.y
          let dz = centerPtr.z - p.z
          let d = (dz * dz + dx * dx) + dy * dy
          if not (d >= bestPtr[]):
            bestPtr[] = d
          true)
        self.elements.add RuntimeLightingElement(distance: sqrt(best), pos: chunkPos, subIndex: sub,
          list: addr node.lists[sub])
      inc sub
      if not (sub < 0x10):
        break
  if self.elements.len != 0:
    stdSort(self.elements, elementLess)
  let start = getTimeS()
  let total = self.elements.len
  if total != 0:
    var i = 0
    while true:
      let cp = self.elements[i].pos
      let origin = initBlockPos(cp, 0)
      let lo = BlockPos(x: origin.x - 0x10, y: origin.y - 0x10, z: origin.z - 0x10)
      let hi = BlockPos(x: origin.x + 0x1f, y: origin.y + 0x1f, z: origin.z + 0x1f)
      let view = newChunkViewSource(self.dimension.getChunkSource(), ChunkSourceLoadMode(0))
      view.move(lo, hi)
      let region = newBlockSource(view.getLevel(), view.getDimension(), view, true, false)
      let chunk = region.getChunk(cp)
      if not chunk.isNil:
        chunk.runtimeRelightSubchunk(region, self.elements[i].subIndex, self.elements[i].list, self.brightnessChanged,
          total < 2)
        var j = 0
        while j < self.brightnessChanged.len:
          region.fireBrightnessChanged(self.brightnessChanged[j])
          inc j
      self.processed.add initBlockPos(cp, cast[int32](self.elements[i].subIndex))
      let now = getTimeS()
      region.destruct()
      view.destruct()
      if 0.0005'f32 < float32(now - start):
        break
      inc i
      if not (i < self.elements.len):
        break
  var k = 0
  while k < self.processed.len:
    let cp = initChunkPos(self.processed[k])
    let node = self.chunks.getPtr(cp)
    if node != nil:
      node[].lists[self.processed[k].y].setLen(0)
      var empty = true
      for s in 0 ..< 16:
        if node[].lists[s].len != 0:
          empty = false
          break
      if empty:
        self.chunks.del(initChunkPos(self.processed[k]))
    inc k
  self.elements.setLen(0)
  self.processed.setLen(0)
  self.brightnessChanged.setLen(0)

proc addBlockToLighting(self: var RuntimeLightingManager, pos: BlockPos) {.impl: "runtimelightingmanager_addBlockToLighting".} =
  let cp = initChunkPos(pos)
  let y = pos.y
  var node = self.chunks.getPtr(cp)
  if node == nil:
    self.chunks.emplace(cp, RuntimeLightingSubchunkList())
    node = self.chunks.getPtr(cp)
  let local = initChunkBlockPos(pos)
  let inSub = int32(local.y) mod 16

  node[].lists[ashr(y, 4)].add SubChunkBlockPos(x: local.x, y: cast[uint8](inSub and 0xff), z: local.z)
  if self.chunks.len != 0 and not self.taskQueued:
    self.taskQueued = true
    let me = addr self
    self.dimension.getLevel().taskGroup.queue(
      proc (): bool {.closure, raises: [].} =
        me[].checkForRelightingTask()
        if me.chunks.len != 0:
          return false
        me.taskQueued = false
        true,
      nil, 1, -1)
