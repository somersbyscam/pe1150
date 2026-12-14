import api
import worldcorehelpers
import game/entity/entitytypes
import sectionpool

proc mkFullBlock(id: uint8, data: uint8): FullBlock =
  FullBlock(id: BlockID(value: id), data: data)

template columnIndex(pos: ChunkBlockPos): int =
  int(cast[uint8]((int(pos.z) * 16 + int(pos.x)) and 0xff))

proc subIndex(pos: ChunkBlockPos): int =
  let y = int32(pos.y)
  let rem = (y - ((cast[int32](cast[uint32](ashr(y, 31)) shr 28) + y) and 0xf0)) and 0xff
  ((int(pos.x) shl 8) + (int(pos.z) shl 4) + int(rem)) and 0xffff

proc extraDataKey(pos: ChunkBlockPos): int32 =
  int32(cast[uint16](((int(pos.x) * 16 + int(pos.z)) * 256 + int(pos.y)) and 0xffff))

proc addSubChunk(self: LevelChunk, skyLit: bool) =
  let sc = allocateSection()
  construct(sc[], skyLit, false)
  self.subChunks[self.subChunkCount] = sc
  inc self.subChunkCount
  self.dirtyCounters[self.dirtyCounterCount] = addr sc.dirtyTicksCounter
  inc self.dirtyCounterCount

proc setSkyLightRaw(self: LevelChunk, pos: ChunkBlockPos, v: uint8) =
  let si = cast[uint32](ashr(int32(pos.y), 4))
  if self.subChunkCount <= si:
    if v == self.defaultBrightness.sky.value:
      return
    while true:
      self.addSubChunk(Brightness.MIN.value < self.defaultBrightness.sky.value)
      if si < self.subChunkCount: break
  let idx = subIndex(pos)
  let sub = self.subChunks[si]
  sub.light[idx] = (sub.light[idx] and 0xf) or (v shl 4)

proc setAllBlockIDsRaw(self: LevelChunk, data: ptr UncheckedArray[uint8], columnHeight: int16) =
  let h = int(columnHeight)
  var maxY = 0'u32
  for col in 0 ..< 0x100:
    if maxY < cast[uint32](int32(h - 1)):
      var y = cast[uint32](int32(h - 1))
      while true:
        if data[col * h + int(y)] != 0:
          maxY = y
        y = y - 1
        if not (maxY < y): break
  if maxY != 0:
    while self.subChunkCount <= (maxY shr 4):
      self.addSubChunk(false)

    for s in 0 ..< int(self.subChunkCount):
      let sub = self.subChunks[s]
      for col in 0 ..< 0x100:
        copyMem(addr sub.blocks[col * 16], addr data[col * h + s * 16], 16)

proc setAllBlockDataRaw(self: LevelChunk, data: ptr UncheckedArray[uint8], columnHeight: int16) =
  let h = int(columnHeight) div 2
  var maxY = 0'u32
  for col in 0 ..< 0x100:
    if maxY < cast[uint32](int32(h - 1)):
      var y = cast[uint32](int32(h - 1))
      while true:
        if data[col * h + int(y)] != 0:
          maxY = y
        y = y - 1
        if not (maxY < y): break
  if maxY != 0:
    while self.subChunkCount <= (maxY shr 3):
      self.addSubChunk(false)
    for s in 0 ..< int(self.subChunkCount):
      let sub = self.subChunks[s]
      for col in 0 ..< 0x100:
        copyMem(addr sub.data[col * 8], addr data[col * h + s * 8], 8)

proc emplaceBlockEntity(self: LevelChunk, be: BlockEntity) =
  var key: ChunkBlockPos
  construct(key, be.getPosition())
  if key notin self.blockEntities:
    self.blockEntities[key] = be
  else:
    be.destruct()
  touch(self.dirtyCounters[1][])

proc takeEntity(self: LevelChunk, entity: Entity): Entity =
  var i = 0
  while i < self.entities.len and self.entities[i] != entity:
    inc i
  if i == self.entities.len:
    return nil
  result = self.entities[i]
  self.entities[i] = self.entities[^1]
  self.entities.setLen(self.entities.len - 1)
  touch(self.dirtyCounters[3][])

proc trimMemoryPool(T: typedesc[LevelChunk]): bool {.impl: "levelchunk_trimMemoryPool".} =
  if LevelChunk.mPool.isNil:
    LevelChunk.mPool = newPoolAllocator(0xb7c)
  LevelChunk.mPool.trim()

proc construct(self: LevelChunk, dimension: Dimension, pos: ChunkPos, readOnly: bool) {.impl: "levelchunk_construct".} =
  self.level = dimension.getLevel()
  self.dimension = dimension
  construct(self.min, pos, 0)
  var m: BlockPos
  construct(m, pos, 0)
  self.max = BlockPos(x: m.x + 0xf, y: int32(dimension.height) - 1 + m.y, z: m.z + 0xf)
  self.position = pos
  self.readOnly = readOnly
  self.generator = nil
  self.loadedFormat = 4
  self.pendingEntities = ""
  self.state = ChunkState(0)
  self.terrainDataState = ChunkTerrainDataState(0)
  self.unk3a = 0
  self.cachedDataState = 0
  discard threadAtomicXchg8(addr self.cachedDataLock, 0)
  self.lastTick = default(Tick)
  self.subChunkCount = 0
  self.finalized = LevelChunkFinalization(0)
  self.onLoadedDone = false
  construct(self.terrainDirty)
  construct(self.blockEntitiesDirty)
  construct(self.unk8c4)
  construct(self.entitiesDirty)
  construct(self.tickQueueDirty)
  self.dirtyCounterCount = 0
  self.entities = @[]
  self.defaultBrightness = dimension.defaultBrightness
  self.tickQueue = create(BlockTickingQueue)
  self.tickQueue.owningChunk = self
  construct(self.tickQueue.random)
  let biome = cast[uint8](dimension.getDefaultBiome() and 0xff)
  for i in 0 ..< 256:
    self.heightmap[i] = 0
    self.biomes[i] = biome
    self.borderBlocks[i] = false
    self.unk934[i] = -999
  self.dirtyCounters[0] = addr self.terrainDirty
  self.dirtyCounters[1] = addr self.blockEntitiesDirty
  self.dirtyCounters[2] = addr self.unk8c4
  self.dirtyCounters[3] = addr self.entitiesDirty
  self.dirtyCounters[4] = addr self.tickQueueDirty
  self.dirtyCounterCount = 5

proc assign(self: LevelChunk, other: LevelChunk): LevelChunk {.impl: "levelchunk_assign".} =
  if self != other:
    self.min = other.min
    self.max = other.max
    self.position = other.position
    self.readOnly = other.readOnly
    self.generator = other.generator
    self.loadedFormat = other.loadedFormat
    swap(self.pendingEntities, other.pendingEntities)
    discard threadAtomicXchg8(addr self.state, cast[uint8](int32(other.state)))
    self.terrainDataState = other.terrainDataState
    self.unk3a = other.unk3a
    self.cachedDataState = other.cachedDataState
    self.lastTick = other.lastTick
    let queue = other.tickQueue
    other.tickQueue = nil
    let oldQueue = self.tickQueue
    self.tickQueue = queue
    if not oldQueue.isNil:
      reset(oldQueue[])
      dealloc(oldQueue)
    self.tickQueue[].setOwningChunk(self)
    let oldCount = self.subChunkCount
    self.subChunkCount = 0
    for i in 0 ..< oldCount:
      if not self.subChunks[i].isNil:
        releaseSection(self.subChunks[i])
      self.subChunks[i] = nil
    var moved = 0'u32
    while moved < other.subChunkCount:
      self.subChunks[self.subChunkCount] = other.subChunks[moved]
      other.subChunks[moved] = nil
      inc self.subChunkCount
      inc moved
    self.subChunkCount = other.subChunkCount
    other.subChunkCount = 0
    self.defaultBrightness = other.defaultBrightness
    self.biomes = other.biomes
    self.grassColors = other.grassColors
    self.heightmap = other.heightmap
    self.biomeStates = move(other.biomeStates)
    other.biomeStates.clear()
    self.borderBlocks = other.borderBlocks
    self.finalized = other.finalized
    self.onLoadedDone = other.onLoadedDone
    self.dirtyCounterCount = 0
    reset(self.terrainDirty)
    self.dirtyCounters[0] = addr self.terrainDirty
    reset(self.blockEntitiesDirty)
    self.dirtyCounters[1] = addr self.blockEntitiesDirty
    reset(self.unk8c4)
    self.dirtyCounters[2] = addr self.unk8c4
    reset(self.entitiesDirty)
    self.dirtyCounters[3] = addr self.entitiesDirty
    reset(self.tickQueueDirty)
    self.dirtyCounters[4] = addr self.tickQueueDirty
    self.dirtyCounterCount = 5
    for i in 0 ..< self.subChunkCount:
      self.dirtyCounters[self.dirtyCounterCount] = addr self.subChunks[i].dirtyTicksCounter
      inc self.dirtyCounterCount
    self.unk934 = other.unk934
    let oldEntities = move(self.entities)
    self.entities = move(other.entities)
    other.entities = @[]
    for e in oldEntities:
      if e != nil:
        e.destruct()
    for be in self.blockEntities.values:
      if be != nil:
        be.destruct()
    self.blockEntities = move(other.blockEntities)
    other.blockEntities.clear()
    self.blockExtraData = move(other.blockExtraData)
    other.blockExtraData.clear()
  self

proc destruct(self: LevelChunk) {.impl: "levelchunk_destruct".} =
  self.blockExtraData.clear()
  for be in self.blockEntities.values:
    if be != nil:
      be.destruct()
  self.blockEntities.clear()
  for e in self.entities:
    if e != nil:
      e.destruct()
  self.entities.setLen(0)
  self.dirtyCounterCount = 0
  self.biomeStates.clear()
  let count = self.subChunkCount
  self.subChunkCount = 0
  for i in 0 ..< count:
    if not self.subChunks[i].isNil:
      releaseSection(self.subChunks[i])
    self.subChunks[i] = nil
  if not self.tickQueue.isNil:
    reset(self.tickQueue[])
    dealloc(self.tickQueue)
  self.tickQueue = nil
  self.pendingEntities = ""

proc placeBlockEntity(self: LevelChunk, blockEntity: BlockEntity) {.impl: "levelchunk_placeBlockEntity".} =
  self.emplaceBlockEntity(blockEntity)

proc createBlockEntity(self: LevelChunk, pos: BlockPos, region: BlockSource, id: BlockID, oldId: BlockID) {.impl: "levelchunk_createBlockEntity".} =
  if id.value == 0:
    return
  let blk = Block.mBlocks[id.value]
  if blk.isNil:
    return
  let oldBlk = Block.mBlocks[oldId.value]
  if blk.hasBlockEntity():
    if not oldBlk.isNil and int32(oldBlk.getBlockEntityType()) == int32(blk.getBlockEntityType()):
      return
    let be = EntityBlock(blk).newBlockEntity(pos, id)
    self.emplaceBlockEntity(be)
    if not region.isNil:
      region.fireBlockEntityChanged(be)

proc createSubChunk(self: LevelChunk, index: uint32, initSkyLight: bool) {.impl: "levelchunk_createSubChunk".} =
  if self.subChunkCount <= index:
    if initSkyLight:
      while true:
        self.addSubChunk(Brightness.MIN.value < self.defaultBrightness.sky.value)
        if not (self.subChunkCount <= index): break
    else:
      while true:
        self.addSubChunk(false)
        if not (self.subChunkCount <= index): break

proc setLight(self: LevelChunk, pos: ChunkBlockPos, brightness: Brightness) {.impl: "levelchunk_setLight".} =
  self.setSkyLightRaw(pos, brightness.value)

proc placeCallbacks(self: LevelChunk, pos: ChunkBlockPos, oldId: BlockID, newId: BlockID, region: BlockSource, blockEntity: BlockEntity) {.impl: "levelchunk_placeCallbacks".} =
  let wpos = pos + self.min
  let newB = newId.value
  let oldB = oldId.value
  if not region.isNil and int32(self.state) == 8:
    let h = int32(self.heightmap[columnIndex(pos)])
    let lb = Block.mLightBlock[newB].value
    var newH = h
    var heightChanged = false
    if not self.dimension.hasCeiling():
      let y = int32(pos.y)
      var rp = pos
      var doRecalc = false
      if lb == 0 and h - 1 <= y:
        doRecalc = true
      elif y >= h:
        rp.y = pos.y + 1
        doRecalc = true
      if doRecalc and self.recalcHeight(rp, region):
        newH = int32(self.heightmap[columnIndex(pos)])
        var p = BlockPos(x: wpos.x, y: 0, z: wpos.z)
        if newH < h:
          p.y = newH
          while true:
            self.dimension.addBlockToLighting(p)
            let more = p.y < h
            inc p.y
            if not more: break
        else:
          p.y = h
          while true:
            self.dimension.addBlockToLighting(p)
            let more = p.y < newH
            inc p.y
            if not more: break
        heightChanged = true
    region.setBorderBlock(wpos, Block.mBlocks[newB].isType(Block.mBorder))
    var needLight = true
    if heightChanged:
      let y = int32(pos.y)
      needLight = (h < y or y < newH) and (y < h or newH < y)
    if (Block.mLightEmission[newB].value != Block.mLightEmission[oldB].value or
        lb != Block.mLightBlock[oldB].value) and needLight:
      self.dimension.addBlockToLighting(wpos)
    if newB != 0 and not self.level.isClientSide():
      construct(region.placeChunkPos, self.position, 0)
      Block.mBlocks[newB].onPlace(region, wpos)
      self.dimension.getCircuitSystem()[].invalidatePos(wpos)
  if blockEntity.isNil:
    self.createBlockEntity(wpos, region, newId, oldId)
    if not region.isNil:
      let be = self.blockEntities.getOrDefault(pos)
      if not be.isNil:
        be.onPlace(region)
  else:
    blockEntity.moveTo(pos + self.min)
    self.emplaceBlockEntity(blockEntity)

proc getHeightmap(self: LevelChunk, pos: ChunkBlockPos): int16 {.impl: "levelchunk_getHeightmap".} =
  self.heightmap[columnIndex(pos)]

proc recalcHeight(self: LevelChunk, pos: ChunkBlockPos, region: BlockSource): bool {.impl: "levelchunk_recalcHeight".} =
  let y = int32(pos.y)
  let col = columnIndex(pos)
  let old = int32(cast[uint16](self.heightmap[col]) and 0xff)
  let top = cast[int16](if y <= old: old else: y)
  let limit = cast[int16](self.subChunkCount shl 4)
  var h = if top < limit: top else: limit
  while h > 0:
    let yy = int32(h) - 1
    var id = BlockID.AIR.value
    let si = cast[uint32](ashr(yy, 4))
    if si < self.subChunkCount and not self.subChunks[si].isNil:
      id = self.subChunks[si].blocks[((int(pos.x) shl 8) + (int(pos.z) shl 4) + int(yy and 0xf)) and 0xffff]
    if Block.mLightBlock[id].value != 0:
      break
    dec h
  let newH = int32(h)
  if newH == old:
    return false
  if not region.isNil:
    let x = int32(pos.x) + self.min.x
    let z = int32(pos.z) + self.min.z
    region.fireAreaChanged(BlockPos(x: x, y: min(newH, old), z: z), BlockPos(x: x, y: max(newH, old), z: z))
  let maxY = cast[int16](self.max.y and 0xffff)
  self.heightmap[col] = if newH < int32(maxY): h else: maxY
  if Brightness.MIN.value < self.defaultBrightness.sky.value:
    var p = pos
    if newH < old:
      for yy in newH ..< old:
        p.y = int16(yy)
        self.setSkyLightRaw(p, Brightness.MAX.value)
    else:
      for yy in old ..< newH:
        p.y = int16(yy)
        self.setSkyLightRaw(p, Brightness.MIN.value)
    return true
  false

proc getBlockEntity(self: LevelChunk, pos: ChunkBlockPos): BlockEntity {.impl: "levelchunk_getBlockEntity".} =
  self.blockEntities.getOrDefault(pos)

proc removeCallbacks(self: LevelChunk, pos: ChunkBlockPos, oldId: BlockID, newId: BlockID, region: BlockSource) {.impl: "levelchunk_removeCallbacks".} =
  let oldBlk = Block.mBlocks[oldId.value]
  var removeBe = false
  if not oldBlk.isNil:
    let newBlk = Block.mBlocks[newId.value]
    if oldBlk.hasBlockEntity():
      removeBe = true
      if not newBlk.isNil:
        removeBe = int32(oldBlk.getBlockEntityType()) != int32(newBlk.getBlockEntityType())
  if region.isNil or int32(self.state) != 8:
    if removeBe:
      let be = self.blockEntities.getOrDefault(pos)
      if not be.isNil:
        be.destruct()
      self.blockEntities.del(pos)
  elif oldId.value != 0:
    oldBlk.onRemove(region, pos + self.min)
    if removeBe:
      let slot = self.blockEntities.getPtr(pos)
      if slot != nil:
        slot[].onRemoved(region)
        var taken = slot[]
        slot[] = nil
        region.fireBlockEntityRemoved(taken)
        if taken != nil:
          taken.destruct()
        self.blockEntities.del(pos)
        touch(self.dirtyCounters[1][])

proc setBlockAndData(self: LevelChunk, pos: ChunkBlockPos, fullBlock: FullBlock, region: BlockSource, blockEntity: BlockEntity): FullBlock {.impl: "levelchunk_setBlockAndData".} =
  let y = int32(pos.y)
  let si = cast[uint32](ashr(y, 4))
  let idx = subIndex(pos)
  var old: FullBlock
  if si < self.subChunkCount:
    let sub = self.subChunks[si]
    if sub.isNil:
      old = mkFullBlock(BlockID.AIR.value, 0)
    else:
      let d = sub.data[idx shr 1]
      old = mkFullBlock(sub.blocks[idx], if (idx and 1) == 0: d and 0xf else: d shr 4)
  else:
    old = FullBlock.AIR
  result = old
  let oldIdV = old.id.value
  let newIdV = fullBlock.id.value
  if oldIdV != newIdV or old.data != fullBlock.data:
    let col = columnIndex(pos)
    if int32(self.unk934[col]) - 1 <= y:
      self.unk934[col] = -999
    while self.subChunkCount <= si:
      self.addSubChunk(Brightness.MIN.value < self.defaultBrightness.sky.value)
    if oldIdV != newIdV:
      self.removeCallbacks(pos, old.id, fullBlock.id, region)
      self.subChunks[si].blocks[idx] = newIdV
    let sub = self.subChunks[si]
    let cur = sub.data[idx shr 1]
    if (idx and 1) == 0:
      sub.data[idx shr 1] = (cur and 0xf0) or (fullBlock.data and 0x0f)
    else:
      sub.data[idx shr 1] = (cur and 0x0f) or (fullBlock.data shl 4)
    if oldIdV != newIdV:
      self.placeCallbacks(pos, old.id, fullBlock.id, region, blockEntity)
    if not region.isNil:
      touch(self.subChunks[si].dirtyTicksCounter)

proc isBlockInChunk(self: LevelChunk, pos: BlockPos): bool {.impl: "levelchunk_isBlockInChunk".} =
  if pos.x < self.min.x: return false
  if pos.z < self.min.z: return false
  if self.max.x < pos.x: return false
  pos.z <= self.max.z

proc getBorder(self: LevelChunk, pos: ChunkBlockPos): bool {.impl: "levelchunk_getBorder".} =
  self.borderBlocks[columnIndex(pos)]

proc setBorder(self: LevelChunk, pos: ChunkBlockPos, border: bool) {.impl: "levelchunk_setBorder".} =
  discard

proc getTickQueue(self: LevelChunk): ptr BlockTickingQueue {.impl: "levelchunk_getTickQueue".} =
  self.tickQueue

proc getTickQueueConst(self: LevelChunk): ptr BlockTickingQueue {.impl: "levelchunk_getTickQueueConst".} =
  self.tickQueue

proc getBrightness(self: LevelChunk, pos: ChunkBlockPos): BrightnessPair {.impl: "levelchunk_getBrightness".} =
  let si = cast[uint32](ashr(int32(pos.y), 4))
  if si < self.subChunkCount:
    let l = self.subChunks[si].light[subIndex(pos)]
    BrightnessPair(sky: Brightness(value: l shr 4), blk: Brightness(value: l and 0xf))
  else:
    self.defaultBrightness

proc getRawBrightness(self: LevelChunk, pos: ChunkBlockPos, skyDampen: Brightness): Brightness {.impl: "levelchunk_getRawBrightness".} =
  let si = cast[uint32](ashr(int32(pos.y), 4))
  if si < self.subChunkCount:
    let l = self.subChunks[si].light[subIndex(pos)]
    let sky = l shr 4
    let blk = l and 0xf
    let damp = skyDampen.value
    let s = if damp < sky: sky - damp else: Brightness.MIN.value
    Brightness(value: if s <= blk: blk else: s)
  else:
    self.defaultBrightness.sky

proc hasEntity(self: LevelChunk, entity: Entity): bool {.impl: "levelchunk_hasEntity".} =
  for e in self.entities:
    if e == entity:
      return true
  false

proc addEntity(self: LevelChunk, entity: Entity) {.impl: "levelchunk_addEntity".} =
  entity.chunkPos = self.position
  self.entities.add entity
  touch(self.dirtyCounters[3][])

proc removeEntity(self: LevelChunk, entity: Entity): Entity {.impl: "levelchunk_removeEntity".} =
  self.takeEntity(entity)

proc removeBlockEntity(self: LevelChunk, pos: BlockPos): BlockEntity {.impl: "levelchunk_removeBlockEntity".} =
  var key: ChunkBlockPos
  construct(key, pos)
  if key in self.blockEntities:
    result = self.blockEntities.getOrDefault(key)
    self.blockEntities.del(key)
  else:
    result = nil

proc isSkyLit(self: LevelChunk, pos: ChunkBlockPos): bool {.impl: "levelchunk_isSkyLit".} =
  int16(cast[uint16](self.heightmap[columnIndex(pos)]) and 0xff) <= pos.y

proc tryChangeState(self: LevelChunk, expected: ChunkState, newState: ChunkState): bool {.impl: "levelchunk_tryChangeState".} =
  threadAtomicCmpXchg8(addr self.state, uint8(int32(expected)), uint8(int32(newState))) == uint8(int32(expected))

proc changeState(self: LevelChunk, expected: ChunkState, newState: ChunkState): ChunkState {.impl: "levelchunk_changeState".} =
  ChunkState(int32(threadAtomicCmpXchg8(addr self.state, uint8(int32(expected)), uint8(int32(newState)))))

proc changeTerrainDataState(self: LevelChunk, expected: ChunkTerrainDataState, newState: ChunkTerrainDataState) {.impl: "levelchunk_changeTerrainDataState".} =
  self.terrainDataState = newState

proc onTickingQueueChanged(self: LevelChunk) {.impl: "levelchunk_onTickingQueueChanged".} =
  touch(self.dirtyCounters[4][])

proc createSubchunkIfValid(self: LevelChunk, index: uint32, initSkyLight: bool) {.impl: "levelchunk_createSubchunkIfValid".} =
  if index < 16:
    self.createSubChunk(index, initSkyLight)

proc getEntities(self: LevelChunk, ignore: Entity, bb: AABB, output: var seq[Unowned[Entity]]) {.impl: "levelchunk_getEntities".} =
  for e in self.entities:
    if e != ignore and e.aabb.intersects(bb):
      output.add unowned(e)

proc getEntities(self: LevelChunk, entityType: EntityType, bb: AABB, output: var seq[Unowned[Entity]], exactType: bool) {.impl: "levelchunk_getEntitiesV2".} =
  for e in self.entities:
    if EntityClassTree.isInstanceOf(e, entityType) != exactType and e.aabb.intersects(bb):
      output.add unowned(e)

proc getEntities(self: LevelChunk): var seq[Entity] {.impl: "levelchunk_getEntitiesV3".} =
  self.entities

proc getBlockEntities(self: LevelChunk): var HashMap[ChunkBlockPos, BlockEntity] {.impl: "levelchunk_getBlockEntities".} =
  self.blockEntities

proc hasBlockEntity(self: LevelChunk, pos: ChunkBlockPos): bool {.impl: "levelchunk_hasBlockEntity".} =
  pos in self.blockEntities

proc setBlockExtraData(self: LevelChunk, pos: ChunkBlockPos, data: uint16): bool {.impl: "levelchunk_setBlockExtraData".} =
  let key = extraDataKey(pos)
  let found = key in self.blockExtraData
  if data == 0:
    if not found:
      return false
    self.blockExtraData.del(key)
  elif not found:
    self.blockExtraData[key] = data
  else:
    if self.blockExtraData.getOrDefault(key) == data:
      return false
    self.blockExtraData[key] = data
  if int32(self.state) == 8:
    touch(self.dirtyCounters[2][])
  true

proc getBlockExtraData(self: LevelChunk, pos: ChunkBlockPos): uint16 {.impl: "levelchunk_getBlockExtraData".} =
  self.blockExtraData.getOrDefault(extraDataKey(pos), 0'u16)

proc hasAnyBlockExtraData(self: LevelChunk): bool {.impl: "levelchunk_hasAnyBlockExtraData".} =
  self.blockExtraData.len != 0

proc setAllBlockIDs(self: LevelChunk, ids: Buffer_span_BlockID, columnHeight: int16) {.impl: "levelchunk_setAllBlockIDs".} =
  self.setAllBlockIDsRaw(cast[ptr UncheckedArray[uint8]](ids.data), columnHeight)

proc setAllBlockData(self: LevelChunk, data: Buffer_span_NibblePair, columnHeight: int16) {.impl: "levelchunk_setAllBlockData".} =
  self.setAllBlockDataRaw(cast[ptr UncheckedArray[uint8]](data.data), columnHeight)

proc tick(self: LevelChunk, player: Player, tick: Tick) {.impl: "levelchunk_tick".} =
  if self.readOnly:
    return
  let level = player.getLevel()
  inc level.tickCounts.chunks
  let random = addr level.getRandom()
  let region = player.getRegion()
  if int32(self.finalized) == 0:
    let a = Vec3(x: float32(self.min.x) + -1.0'f32, y: float32(self.min.y), z: float32(self.min.z) + -1.0'f32)
    let b = Vec3(x: float32(self.max.x) + 1.0'f32, y: float32(self.max.y), z: float32(self.max.z) + 1.0'f32)
    var bb: AABB
    construct(bb, a, b)
    if region.hasChunksAt(bb) and not self.tickQueue[].tickPendingTicks(region, tick, 100, true):
      self.finalized = LevelChunkFinalization(1)
  else:
    if self.pendingEntities.len != 0:
      if not region.isNearUnloadedChunks(self.position):
        let input = StringByteInput(idx: 0, size: int32(self.pendingEntities.len), buffer: addr self.pendingEntities)
        var links: seq[EntityLink]
        if input.size != 0:
          while true:
            self.deserializeEntity(region, input, links)
            if input.size == input.idx: break
        for l in links:
          if l.a.id != l.b.id:
            let rider = level.fetchEntity(l.a, false)
            let ride = level.fetchEntity(l.b, false)
            if not rider.isNil and not ride.isNil:
              discard ride.startRiding(rider)
        Util.freeStringMemory(self.pendingEntities)
        self.lastTick = tick
        return
    if int32(self.finalized) == 1:
      level.getSpawner()[].postProcessSpawnMobs(region, self.min.x, self.min.z, random[])
      self.dimension.getChunkSource().postProcessMobsAt(region, self.min.x, self.min.z, random[])
      for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
        self.dirtyCounters[i][] = DirtyTicksCounter.max()
      self.finalized = LevelChunkFinalization(2)
    if not level.isClientSide():
      self.tickBlocks(player)
      if self.tickQueue[].tickPendingTicks(region, tick, 100, false):
        touch(self.dirtyCounters[4][])
      var removed: seq[Entity]
      var i = 0
      while i < self.entities.len:
        let e = self.entities[i]
        if e.isRemoved():
          removed.add e
        elif e.ride.isNil and not e.isGlobal():
          inc ProfilerLite.gProfilerLiteInstance.scopes[8].count
          discard e.tick(region)
        inc i
      for r in removed:
        let taken = self.takeEntity(r)
        if not taken.isNil:
          level.queueEntityRemoval(taken, false)
      let net = level.getNetEventCallback()
      for e in self.entities:
        if not e.isNil:
          let d = addr e.getEntityData()
          if d.minDirty <= d.maxDirty:
            if not net.isNil:
              let packet = SetEntityDataPacket(unk4: 2, unk8: 1, runtimeId: e.getRuntimeID(), items: d[].packDirty())
              level.getPacketSender().send(packet)
            touch(self.dirtyCounters[4][])
      if not net.isNil:
        for e in self.entities:
          if not e.isGlobal():
            e.sendMotionPacketIfNeeded()
    self.tickBlockEntities(region)
    if not self.level.isClientSide():
      var origin: BlockPos
      construct(origin, self.position, 0)
      self.dimension.getCircuitSystem()[].updateBlocks(region, origin)
    if self.entities.len != 0:
      touch(self.dirtyCounters[3][])
    for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
      incr(self.dirtyCounters[i][])
  self.lastTick = tick

proc getPosition(self: LevelChunk): ChunkPos {.impl: "levelchunk_getPosition".} =
  self.position

proc deserializeEntity(self: LevelChunk, region: BlockSource, input: IDataInput, links: var seq[EntityLink]) {.impl: "levelchunk_deserializeEntity".} =
  let tag = NbtIo.read(input)
  var entity = EntityFactory.loadEntity(tag)
  if entity.isNil:
    discard EntityFactory.fixLegacyEntity(region, tag)
    return
  if entity.hasCategory(EntityCategory(4)):
    entity.unk1da = true
  var x = entity.pos.x
  var lo = maxss(float32(self.min.x), x)
  entity.pos.x = if float32(self.max.x + 1) < x: float32(self.max.x + 1) else: lo
  x = entity.pos.z
  lo = maxss(float32(self.min.z), x)
  entity.pos.z = if float32(self.max.z + 1) < x: float32(self.max.z + 1) else: lo
  if entity.isAutonomous():
    entity.destruct()
    return
  let added =
    if not entity.isGlobal(): self.level.addEntity(region, entity)
    else: self.level.addGlobalEntity(region, entity)
  if not added.isNil:
    entity.loadLinks(tag, links)
    var cur = tag
    while cur.contains(Entity.RIDING_TAG, TagType(10)):
      let rider = EntityFactory.loadEntity(cur.getCompound(Entity.RIDING_TAG))
      if not rider.isNil:
        discard self.level.addEntity(region, rider)
        discard entity.startRiding(rider)
      cur = cur.getCompound(Entity.RIDING_TAG)
      entity = rider

proc setUnsaved(self: LevelChunk) {.impl: "levelchunk_setUnsaved".} =
  for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
    self.dirtyCounters[i][] = DirtyTicksCounter.max()

proc spawnLightningBolt(pos: Vec3, region: BlockSource) =
  let id = initEntityDefinitionIdentifier(EntityType(0x5d))
  let bolt = EntityFactory.createSpawnedEntity(id, nil, pos, Vec2.ZERO)
  if not bolt.isNil:
    bolt.moveTo(pos, Vec2(x: 0'f32, y: 0'f32))
    discard region.getLevel().addGlobalEntity(region, bolt)

proc nextTickRandom(): uint32 =
  LevelChunk.mTickRandom = LevelChunk.mTickRandom * 3'u32 + 0x3c6ef35f'u32
  LevelChunk.mTickRandom

proc tickBlocks(self: LevelChunk, player: Player) {.impl: "levelchunk_tickBlocks".} =
  let level = player.getLevel()
  let region = player.getRegion()
  let random = addr level.getRandom()
  let cx = self.position.x shl 4
  let cz = self.position.z shl 4
  let weather = region.getDimension2().getWeather()
  let lightning = weather.getLightningLevel(1.0'f32)
  let chance = cast[uint32](ftoi((1.0'f32 - lightning) * 100000.0'f32 + lightning * 3000.0'f32))
  if chance == 0 or random[].genrand_int32() mod chance == 0:
    if weather.isLightning():
      let rv = nextTickRandom()
      var p = BlockPos(x: cast[int32]((rv shr 2) and 0xf) or cx, y: self.max.y + 1, z: cast[int32]((rv shr 10) and 0xf) or cz)
      p = region.getTopRainBlockPos(p)
      var v: Vec3
      construct(v, p)
      spawnLightningBolt(v, region)
  if weather.isRaining() and weather.isLightning():
    if level.getGameRules().getBool(GameRules.DO_MOB_SPAWNING):
      if random[].genrand_int32() mod 100000'u32 == 0:
        let difficulty = int32(self.level.getDifficulty())
        var spawnTrap = false
        if difficulty == 1:
          spawnTrap = random[].genrand_int32() mod 0x86'u32 == 0
        elif difficulty == 3:
          spawnTrap = random[].genrand_int32() mod 0x2d'u32 == 0
        elif difficulty == 2:
          spawnTrap = random[].genrand_int32() mod 0x43'u32 == 0
        if spawnTrap:
          let rv = LevelChunk.mTickRandom
          var p = BlockPos(x: cast[int32](rv and 0xf) or cx, y: 0, z: cast[int32]((rv shr 8) and 0xf) or cz)
          p = self.findLightningTarget(p, region)
          if weather.isRainingAt(region, p):
            let id = initEntityDefinitionIdentifier("minecraft",
              GlobalScope.entityTypeToString(EntityType(0x215b1a), EntityTypeNamespaceRules(0)), "minecraft:set_trap")
            var v: Vec3
            construct(v, p)
            let horse = EntityFactory.createSpawnedEntity(id, nil, v, Vec2.ZERO)
            if not horse.isNil:
              horse.setPersistent()
              discard region.getLevel2().addEntity(region, horse)
              var v2: Vec3
              construct(v2, p)
              spawnLightningBolt(v2, region)
  let rv = nextTickRandom()
  var top = BlockPos(x: cast[int32]((rv shr 2) and 0xf) or cx, y: self.max.y + 1, z: cast[int32]((rv shr 10) and 0xf) or cz)
  top = region.getTopRainBlockPos(top)
  if (random[].genrand_int32() and 0xf) == 0:
    let below = BlockPos(x: top.x, y: top.y - 1, z: top.z)
    if region.shouldFreezeIgnoreNeighbors(below):
      discard region.removeBlock(below)
      discard region.setBlock(below.x, below.y, below.z, Block.mIce.blockId, 2)
  let biome = region.getBiome(top)
  let rain = weather.getRainLevel(0.0'f32)
  let downfall = biome.getDownfall() * rain
  if downfall > 0.0'f32:
    let threshold = Biome.RAIN_TEMP_THRESHOLD
    let n = ftoi(-512.0'f32 * downfall) + 0x100
    let m = cast[uint32](if 0xf < n: n else: 0x10'i32)
    if m == 0 or random[].genrand_int32() mod m == 0:
      discard weather.tryToPlaceTopSnow(region, top, true, true)
    if not (threshold >= biome.temperature):
      let below = BlockPos(x: top.x, y: top.y - 1, z: top.z)
      region.getBlock(below).handleRain(region, below, downfall)
  var count = self.subChunkCount
  var n = ftoi(float32(float64(cast[uint32](ashr(cast[int32](count * 4), 2)))) * 2.5'f32)
  if n != 0:
    let h = ashr(cast[int32](count shl 20), 16)
    while true:
      let r = nextTickRandom()
      let y = cast[int16]((ashr(cast[int32](r), 18) mod h) and 0xffff)
      let pos = ChunkBlockPos(x: uint8((r shr 2) and 0xf), z: uint8((r shr 10) and 0xf), y: y)
      var id = BlockID.AIR.value
      let si = cast[uint32](ashr(int32(y), 4))
      if si < count and not self.subChunks[si].isNil:
        id = self.subChunks[si].blocks[subIndex(pos)]
      if Block.mShouldTick[id]:
        Block.mBlocks[id].tick(region, pos + self.min, random[])
      dec n
      if n == 0:
        break
      count = self.subChunkCount

proc tickBlockEntities(self: LevelChunk, region: BlockSource) {.impl: "levelchunk_tickBlockEntities".} =
  var list: seq[(ChunkBlockPos, BlockEntity)]
  for k, v in self.blockEntities.pairs:
    list.add (k, v)
  let random = addr region.getLevel2().getRandom()
  for i in 1 ..< list.len:
    let j = int(random[].genrand_int32() mod uint32(i + 1))
    if i != j:
      swap(list[i], list[j])
  for (k, be) in list:
    if k in self.blockEntities and self.blockEntities.getOrDefault(k) == be:
      be.tick(region)

proc tickRedstoneBlocks(self: LevelChunk, region: BlockSource) {.impl: "levelchunk_tickRedstoneBlocks".} =
  if not self.level.isClientSide():
    var origin: BlockPos
    construct(origin, self.position, 0)
    self.dimension.getCircuitSystem()[].updateBlocks(region, origin)

proc tickEntitiesDirty(self: LevelChunk) {.impl: "levelchunk_tickEntitiesDirty".} =
  if self.entities.len != 0:
    touch(self.dirtyCounters[3][])

proc findLightningTarget(self: LevelChunk, pos: BlockPos, region: BlockSource): BlockPos {.impl: "levelchunk_findLightningTarget".} =
  var top = region.getTopRainBlockPos(pos)
  var a, b: Vec3
  construct(a, self.min)
  construct(b, self.max)
  var bb: AABB
  construct(bb, a, b)
  var list: seq[Unowned[Entity]]
  self.getEntities(EntityType(0x1300), bb, list, false)
  if list.len == 0:
    if top.y == -1:
      top.y = 1
    return top
  let random = addr region.getLevel2().getRandom()
  let i = int(random[].genrand_int32() mod uint32(list.len))
  construct(result, list[i].getPos())

proc serialize2DMaps(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serialize2DMaps".} =
  output.writeBytes(addr self.heightmap, 0x200)
  output.writeBytes(addr self.biomes, 0x100)

proc serializeBorderBlocks(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeBorderBlocks".} =
  var list: seq[uint8]
  for i in 0 ..< 0x100:
    if self.borderBlocks[i]:
      list.add uint8(i)
  output.writeByte(cast[int8](uint8(list.len and 0xff)))
  for b in list:
    output.writeByte(cast[int8](b))

proc serializeTicks(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeTicks".} =
  let tag = newCompoundTag()
  self.tickQueue[].save(tag)
  Tag.writeNamedTag(tag.getName(), tag, output)

proc serializeFinalization(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeFinalization".} =
  output.writeInt(int32(self.finalized))

proc serializeBlockEntities(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeBlockEntities".} =
  for be in self.blockEntities.values:
    let tag = newCompoundTag()
    if be.save(tag):
      Tag.writeNamedTag(tag.getName(), tag, output)

proc serializeBlockExtraData(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeBlockExtraData".} =
  output.writeInt(int32(self.blockExtraData.len))
  for k, v in self.blockExtraData.pairs:
    output.writeInt(k)
    output.writeShort(cast[int16](v))

proc serializeBiomeStates(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeBiomeStates".} =
  output.writeByte(cast[int8](uint8(self.biomeStates.len and 0xff)))
  for k, v in self.biomeStates.pairs:
    output.writeByte(cast[int8](k))
    output.writeByte(cast[int8](v.snowLevel))

proc serializeEntities(self: LevelChunk, output: IDataOutput) {.impl: "levelchunk_serializeEntities".} =
  for e in self.entities:
    let tag = newCompoundTag()
    if e.save(tag):
      Tag.writeNamedTag(tag.getName(), tag, output)
  if self.pendingEntities.len != 0:
    output.writeBytes(addr self.pendingEntities[0], uint32(self.pendingEntities.len))

proc legacyDeserializeTerrain(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_legacyDeserializeTerrain".} =
  var buf = newSeq[uint8](0x8000)
  var heights: array[0x100, uint8]
  let p = cast[ptr UncheckedArray[uint8]](addr buf[0])
  discard input.readBytes(p, 0x8000)
  self.setAllBlockIDsRaw(p, 0x80)
  discard input.readBytes(p, 0x4000)
  self.setAllBlockDataRaw(p, 0x80)
  discard input.readBytes(p, 0x4000)
  discard input.readBytes(p, 0x4000)
  discard input.readBytes(addr heights, 0x100)
  for i in 0 ..< 0x100:
    self.heightmap[i] = int16(heights[i])
  discard input.readBytes(p, 0x400)
  for i in 0 ..< 0x100:
    self.biomes[i] = buf[i * 4]
  self.checkBiomeStates()

proc checkBiomeStates(self: LevelChunk) {.impl: "levelchunk_checkBiomeStates".} =
  let threshold = Biome.RAIN_TEMP_THRESHOLD
  for i in 0 ..< 256:
    if Biome.getBiome(int32(self.biomes[i])).isNil:
      self.biomes[i] = cast[uint8](Biome.DEFAULT.id and 0xff)
    let b = Biome.getBiome(int32(self.biomes[i]))
    let id = cast[uint8](b.id and 0xff)
    if b.maxSnowLevel <= 0.0'f32:
      self.biomeStates.del(id)
    elif not (threshold > b.temperature):
      self.biomeStates.del(id)
    elif id notin self.biomeStates:
      self.biomeStates[id] = BiomeChunkState(snowLevel: 0)

proc deserialize2DMaps(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserialize2DMaps".} =
  discard input.readBytes(addr self.heightmap, 0x200)
  discard input.readBytes(addr self.biomes, 0x100)
  self.checkBiomeStates()

proc deserialize2DMapsLegacy(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserialize2DMapsLegacy".} =
  discard input.readBytes(addr self.heightmap, 0x200)
  var buf: array[0x400, uint8]
  discard input.readBytes(addr buf, 0x400)
  for i in 0 ..< 0x100:
    self.biomes[i] = buf[i * 4]
  self.checkBiomeStates()

proc deserializeBlockEntities(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeBlockEntities".} =
  for old in self.blockEntities.values:
    if old != nil:
      old.destruct()
  self.blockEntities.clear()
  while input.numBytesLeft() != 0:
    let tag = NbtIo.read(input)
    if not tag.isNil:
      let be = BlockEntity.loadStatic(tag)
      if not be.isNil:
        var cpos: ChunkBlockPos
        construct(cpos, be.getPosition())
        var id = BlockID.AIR.value
        let si = cast[uint32](ashr(int32(cpos.y), 4))
        if si < self.subChunkCount and not self.subChunks[si].isNil:
          id = self.subChunks[si].blocks[subIndex(cpos)]
        let blk = Block.mBlocks[id]
        if not blk.isNil and blk.hasBlockEntity():
          self.emplaceBlockEntity(be)
        else:
          be.destruct()

proc deserializeBorderBlocks(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeBorderBlocks".} =
  var n = input.readByte()
  while n != 0:
    let i = cast[uint8](input.readByte())
    self.borderBlocks[i] = true
    n = n -% 1

proc deserializeBlockExtraData(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeBlockExtraData".} =
  var n = input.readInt()
  while n > 0:
    let key = input.readInt()
    let v = input.readShort()
    self.blockExtraData[key] = cast[uint16](v)
    dec n

proc deserializeBiomeStates(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeBiomeStates".} =
  let n = cast[uint8](input.readByte())
  self.biomeStates.clear()
  for i in 0 ..< int(n):
    let id = cast[uint8](input.readByte())
    let v = cast[uint8](input.readByte())
    self.biomeStates[id] = BiomeChunkState(snowLevel: v)

proc deserializeTicks(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeTicks".} =
  let tag = NbtIo.read(input)
  if not tag.isNil:
    self.tickQueue[].load(tag)

proc deserializeSubChunk(self: LevelChunk, index: uint8, input: IDataInput) {.impl: "levelchunk_deserializeSubChunk".} =
  while self.subChunkCount <= uint32(index):
    self.addSubChunk(Brightness.MIN.value < self.defaultBrightness.sky.value)
  self.subChunks[index][].deserialize(input)

proc deserializeSubChunkLighting(self: LevelChunk, index: uint8, input: IDataInput) {.impl: "levelchunk_deserializeSubChunkLighting".} =
  self.subChunks[index][].deserializeLighting(input)

proc deserializeFinalization(self: LevelChunk, input: IDataInput) {.impl: "levelchunk_deserializeFinalization".} =
  self.finalized = LevelChunkFinalization(input.readInt())

proc isSubChunkKey(self: LevelChunk, key: string): bool {.impl: "levelchunk_isSubChunkKey".} =
  if key.len != 2:
    return false
  let c = cast[int8](key[1])
  if c < 0:
    return false
  let h = self.max.y + 1
  c < cast[int8](ashr(h + cast[int32](cast[uint32](ashr(h, 31)) shr 28), 4) and 0xff)

proc deserialize(self: LevelChunk, input: var KeyValueInput): bool {.impl: "levelchunk_deserialize".} =
  self.finalized = LevelChunkFinalization(2)
  let currentFormat = SharedConstants.CurrentLevelChunkFormat
  for i in 0 ..< input.entries.len:
    let e = input.entries[i]
    let stream = StringByteInput(idx: e.start, size: (if e.stop == 0: int32(input.buffer.len) else: e.stop),
      buffer: addr input.buffer)
    let tag = if e.key.len == 0: '\0' else: e.key[0]
    case tag
    of '-':
      self.deserialize2DMaps(stream)
    of '.':
      self.deserialize2DMapsLegacy(stream)
    of '/':
      if self.isSubChunkKey(e.key):
        self.deserializeSubChunk(cast[uint8](e.key[1]), stream)
    of '0':
      self.legacyDeserializeTerrain(stream)
      for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
        self.dirtyCounters[i][] = DirtyTicksCounter.max()
    of '1':
      self.deserializeBlockEntities(stream)
    of '2':
      self.pendingEntities.setLen(int(stream.size - stream.idx))
      if self.pendingEntities.len != 0:
        discard stream.readBytes(addr self.pendingEntities[0], uint32(self.pendingEntities.len))
    of '3':
      let ticks = NbtIo.read(stream)
      if not ticks.isNil:
        self.tickQueue[].load(ticks)
    of '4':
      self.deserializeBlockExtraData(stream)
    of '5':
      self.deserializeBiomeStates(stream)
    of '6':
      var v = 0'i32
      discard stream.readBytes(addr v, 4)
      self.finalized = LevelChunkFinalization(v)
    of 'v':
      var v = 0'u8
      discard stream.readBytes(addr v, 1)
      self.loadedFormat = cast[int8](v)
      if v != currentFormat:
        for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
          self.dirtyCounters[i][] = DirtyTicksCounter.max()
    else:
      discard
  result = true

proc blockIdAtRaw(self: LevelChunk, x, z: uint8, y: int32): uint8 =
  result = BlockID.AIR.value
  let si = cast[uint32](ashr(y, 4))
  if si < self.subChunkCount and not self.subChunks[si].isNil:
    result = self.subChunks[si].blocks[((int(x) shl 8) + (int(z) shl 4) + int(y and 0xf)) and 0xffff]

proc isTopSolid(mat: Material, includeLeaves: bool, a3: bool): bool =
  if mat.isType(MaterialType(7)):
    return a3
  if includeLeaves and mat.isType(MaterialType(5)):
    return true
  mat.getBlocksMotion()

proc getAboveTopSolidBlock(self: LevelChunk, pos: ChunkBlockPos, includeWater: bool, includeLeaves: bool, a3: bool): int32 {.impl: "levelchunk_getAboveTopSolidBlock".} =
  let top = cast[int16]((self.subChunkCount shl 4) and 0xffff)
  var y = int32(if pos.y < top: pos.y else: top)
  if y > 0 and not includeWater:
    var yy = y
    y = 0
    while yy >= 1:
      if not isTopSolid(Block.mBlocks[self.blockIdAtRaw(pos.x, pos.z, yy)].getMaterial(), includeLeaves, a3):
        y = yy
        break
      dec yy
  if y < 0:
    return 0
  while true:
    if isTopSolid(Block.mBlocks[self.blockIdAtRaw(pos.x, pos.z, y)].getMaterial(), includeLeaves, a3):
      return int32(cast[int16]((y + 1) and 0xffff))
    if y <= 0:
      break
    dec y
  0

proc isAABBOverlappingChunk(self: LevelChunk, min: BlockPos, max: BlockPos): bool {.impl: "levelchunk_isAABBOverlappingChunk".} =
  if min.x < self.max.x:
    if self.min.x < max.x:
      if min.z < self.max.z:
        return self.min.z < max.z
  false

proc isAABBFullyInChunk(self: LevelChunk, min: BlockPos, max: BlockPos): bool {.impl: "levelchunk_isAABBFullyInChunk".} =
  if self.max.x < max.x: false
  elif min.x < self.min.x: false
  elif self.max.z < max.z: false
  else: self.min.z <= min.z

proc needsSaving(self: LevelChunk, wait: int32, maxWait: int32): bool {.impl: "levelchunk_needsSaving".} =
  if cast[uint8](int32(self.state) and 0xff) > 7 and not self.readOnly:
    for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
      if wait <= self.dirtyCounters[i][].getTicksSinceLastChange():
        return true
      if maxWait < self.dirtyCounters[i][].getTotalDirtyTicks():
        return true
  false

proc isDirty(self: LevelChunk): bool {.impl: "levelchunk_isDirty".} =
  if cast[uint8](int32(self.state) and 0xff) > 7 and not self.readOnly:
    for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
      if -1 < self.dirtyCounters[i][].getTicksSinceLastChange():
        return true
      if 0 < self.dirtyCounters[i][].getTotalDirtyTicks():
        return true
  false

proc getBiome(self: LevelChunk, pos: ChunkBlockPos): Biome {.impl: "levelchunk_getBiome".} =
  Biome.getBiome(int32(self.biomes[columnIndex(pos)]))

proc setBiome(self: LevelChunk, biome: Biome, pos: ChunkBlockPos) {.impl: "levelchunk_setBiome".} =
  let id = cast[uint8](biome.id and 0xff)
  self.biomes[columnIndex(pos)] = id
  if biome.maxSnowLevel <= 0.0'f32 or Biome.RAIN_TEMP_THRESHOLD <= biome.temperature:
    if self.biomeStates.len != 0:
      self.biomeStates.del(id)
  elif id notin self.biomeStates:
    self.biomeStates[id] = BiomeChunkState(snowLevel: 0)

proc setGrassColor(self: LevelChunk, color: int32, pos: ChunkBlockPos) {.impl: "levelchunk_setGrassColor".} =
  self.grassColors[columnIndex(pos)] = cast[uint32](color) or 0xff000000'u32

proc getGrassColor(self: LevelChunk, pos: ChunkBlockPos): int32 {.impl: "levelchunk_getGrassColor".} =
  cast[int32](self.grassColors[columnIndex(pos)])

proc wasTickedThisTick(self: LevelChunk, tick: Tick): bool {.impl: "levelchunk_wasTickedThisTick".} =
  tick.t <= self.lastTick.t

proc relightCoord(rl: SubChunkRelighter, x, y, z: int32): uint32 =
  (uint32(x and 0xf) shl (rl.coordMasks[6] and 0x1f)) or uint32(y and 0xf) or
    (cast[uint32](y div 16) shl (rl.coordMasks[9] and 0x1f)) or
    (cast[uint32](z div 16) shl (rl.coordMasks[10] and 0x1f)) or
    (uint32(z and 0xf) shl (rl.coordMasks[3] and 0x1f)) or
    (cast[uint32](x div 16) shl (rl.coordMasks[11] and 0x1f))

proc generateOriginalLightingSubChunk(self: LevelChunk, region: BlockSource, index: uint32) {.impl: "levelchunk_generateOriginalLightingSubChunk".} =
  var rl = initSubChunkRelighter(region, index, self.position, false, false)
  for z in 0x10'i32 .. 0x1f'i32:
    for x in 0x10'i32 .. 0x1f'i32:
      for y in 0x10'i32 .. 0x1f'i32:
        let c = relightCoord(rl, x, y, z)
        let sub = rl.subChunks[(c shr (rl.coordMasks[11] and 0x1f)) and rl.coordMasks[7]][
          (c shr (rl.coordMasks[10] and 0x1f)) and rl.coordMasks[7]][
          (c shr (rl.coordMasks[9] and 0x1f)) and rl.coordMasks[7]]
        var id = rl.airId
        var light = rl.defaultLight
        if not sub.isNil:
          let idx = ((rl.coordMasks[4] and c) shr (rl.coordMasks[5] and 0x1f)) or
            ((rl.coordMasks[1] and c) shr (rl.coordMasks[2] and 0x1f)) or (rl.coordMasks[0] and c)
          id = sub.blocks[idx]
          light = sub.light[idx]
        let emission = Block.mLightEmission[id].value and 0xf
        if (light shr 4) != Brightness.MIN.value or emission != Brightness.MIN.value:
          rl.setAndPropagateLight(Pos(x: x, y: y, z: z), (light and 0xf0) or emission)
  rl.runPropagation()
  destruct(rl)

proc generateOriginalLighting(self: LevelChunk, source: ChunkViewSource): bool {.impl: "levelchunk_generateOriginalLighting".} =
  let area = source.getArea()
  let center = source.getExistingChunk(ChunkPos(x: area.bounds.min.x + 1, z: area.bounds.min.z + 1))
  var owns = PostprocessingManager.instance.tryLock(center.position)
  if owns.toBool():
    let region = newBlockSource(source.getLevel(), source.getDimension(), source, false, true)
    let count = self.subChunkCount
    var i = 0'u32
    while i < count:
      self.generateOriginalLightingSubChunk(region, i)
      inc i
    destruct(region)
    result = true
  else:
    result = false
  destruct(owns)

proc runtimeRelightSubchunk(self: LevelChunk, region: BlockSource, index: uint32, toDo: ptr seq[SubChunkBlockPos], brightnessChanged: var seq[BlockPos], a4: bool) {.impl: "levelchunk_runtimeRelightSubchunk".} =
  if toDo.isNil:
    return
  var rl = initSubChunkRelighter(region, index, self.position, true, true)
  for p in toDo[]:
    rl.enforceLightingInvariantAndPropagate(relightCoord(rl, scbX(p) + 0x10, scbY(p) + 0x10, scbZ(p) + 0x10))
  if not a4:

    for u in 0x10'i32 ..< 0x1f'i32:
      for v in 0x10'i32 ..< 0x1f'i32:
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, 0x10, u, v))
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, 0x1f, u, v))
    for u in 0x10'i32 ..< 0x1f'i32:
      for v in 0x10'i32 ..< 0x1f'i32:
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, u, 0x10, v))
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, u, 0x1f, v))
    for u in 0x10'i32 ..< 0x1f'i32:
      for v in 0x10'i32 ..< 0x1f'i32:
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, u, v, 0x10))
        rl.enforceLightingInvariantAndPropagate(relightCoord(rl, u, v, 0x1f))
  rl.runInvariantPropagation()
  var touched: seq[Pos]
  rl.getTouchedSubChunks(touched)
  brightnessChanged.setLen(0)
  var base: BlockPos
  construct(base, self.position, 0)
  base.x = base.x + 8
  base.y = cast[int32]((index shl 4) or 8)
  base.z = base.z + 8
  for t in touched:
    brightnessChanged.add BlockPos(x: t.x * 0x10 - 0x10 + base.x, y: t.y * 0x10 - 0x10 + base.y, z: t.z * 0x10 - 0x10 + base.z)
  destruct(rl)

proc recomputeHeightMap(self: LevelChunk, resetLighting: bool) {.impl: "levelchunk_recomputeHeightMap".} =
  let top = cast[int16]((self.subChunkCount * 16) and 0xffff)
  let lo = Brightness.MIN.value
  let hi = if lo < self.defaultBrightness.sky.value: Brightness.MAX.value else: lo
  let above = (hi shl 4) or (lo and 0x0f)
  let below = (lo shl 4) or (lo and 0x0f)
  let maxY = cast[int16](self.max.y and 0xffff)
  for x in 0 ..< 16:
    if top - 1 < 0:
      for z in 0 ..< 16:
        self.heightmap[x + z * 16] = if top < maxY: top else: maxY
        self.unk934[x + z * 16] = -999
    else:
      for z in 0 ..< 16:
        let col = z * 16 + x
        let base = z * 16 + x * 256
        var y = top
        while true:
          let yy = int32(y) - 1
          let idx = (int(yy and 0xf) + base) and 0xffff
          let sub = self.subChunks[ashr(yy, 4)]
          if Block.mLightBlock[sub.blocks[idx]].value != 0:
            break
          if resetLighting:
            sub.light[idx] = above
          dec y
          if y == 0: break
        self.heightmap[col] = if maxY <= y: maxY else: y
        self.unk934[col] = -999
        if y - 1 >= 0 and resetLighting:
          var yy = int32(y) - 1
          while yy >= 0:
            self.subChunks[ashr(yy, 4)].light[(int(yy and 0xf) + base) and 0xffff] = below
            dec yy

proc getTopRainBlockPos(self: LevelChunk, pos: ChunkBlockPos): BlockPos {.impl: "levelchunk_getTopRainBlockPos".} =
  let col = (int(pos.z) * 16) or int(pos.x)
  var h = self.unk934[col]
  if h == -999:
    let count = self.subChunkCount
    var top = -1'i32
    var y = int32(cast[int16]((count shl 4) and 0xffff))
    while y > 0:

      let mat = Block.mBlocks[self.blockIdAtRaw(pos.x, pos.z, y)].getMaterial()
      if mat.getBlocksMotion() or mat.isLiquid():
        top = y + 1
        break
      dec y
    let limit = ashr(cast[int32](count shl 20), 16)
    h = if top <= limit: cast[int16](top and 0xffff) else: cast[int16](limit and 0xffff)
    self.unk934[col] = h
  BlockPos(x: int32(pos.x) + self.min.x, y: int32(h), z: int32(pos.z) + self.min.z)

proc setPendingEntities(self: LevelChunk, entities: var string) {.impl: "levelchunk_setPendingEntities".} =
  swap(self.pendingEntities, entities)

proc hasEntitiesToSerialize(self: LevelChunk): bool {.impl: "levelchunk_hasEntitiesToSerialize".} =
  self.entities.len != 0 or self.pendingEntities.len != 0

proc getState(self: LevelChunk): ChunkState {.impl: "levelchunk_getState".} =
  self.state

proc getTerrainDataState(self: LevelChunk): ChunkTerrainDataState {.impl: "levelchunk_getTerrainDataState".} =
  self.terrainDataState

proc setSaved(self: LevelChunk) {.impl: "levelchunk_setSaved".} =
  for i in 0 ..< int(self.dirtyCounterCount and 0x3fffffff):
    var fresh: DirtyTicksCounter
    construct(fresh)
    self.dirtyCounters[i][] = fresh

proc onBlockEntityChanged(self: LevelChunk) {.impl: "levelchunk_onBlockEntityChanged".} =
  touch(self.dirtyCounters[1][])

proc onLoaded(self: LevelChunk, region: BlockSource) {.impl: "levelchunk_onLoaded".} =
  construct(region.placeChunkPos, self.position, 0)
  if not region.getLevel2().isClientSide() and not self.onLoadedDone:
    let air = Block.mAir.blockId.value
    for x in 0 ..< 16:
      for z in 0 ..< 16:
        if cast[int16]((self.subChunkCount shl 4) and 0xffff) >= 0:
          var y = 0'i32
          while true:
            var id = BlockID.AIR.value
            let si = cast[uint32](ashr(y, 4))
            if si < self.subChunkCount and not self.subChunks[si].isNil:
              id = self.subChunks[si].blocks[(((y and 0xf) or (int32(x) shl 8)) + int32(z) * 16) and 0xffff]
            if id != air:
              Block.mBlocks[id].onLoaded(region, BlockPos(x: int32(x) + self.min.x, y: y + self.min.y, z: int32(z) + self.min.z))
            y = int32(cast[int16]((y + 1) and 0xffff))
            if not (int16(y) <= cast[int16]((self.subChunkCount shl 4) and 0xffff)): break
  self.onLoadedDone = true

proc isOnLoadedDone(self: LevelChunk): bool {.impl: "levelchunk_isOnLoadedDone".} =
  self.onLoadedDone

proc needsUpgradeFix(self: LevelChunk): bool {.impl: "levelchunk_needsUpgradeFix".} =
  self.loadedFormat < 4

proc upgradeFix(self: LevelChunk) {.impl: "levelchunk_upgradeFix".} =
  if self.loadedFormat < 4:
    let bed = Block.mBed.blockId.value
    for x in 0 ..< 16:
      for z in 0 ..< 16:
        var y = 0'i16
        while y < cast[int16]((self.subChunkCount shl 4) and 0xffff):
          let pos = ChunkBlockPos(x: uint8(x), z: uint8(z), y: y)
          var id = FullBlock.AIR.id.value
          let si = cast[uint32](ashr(int32(y), 4))
          if si < self.subChunkCount:
            id = BlockID.AIR.value
            if not self.subChunks[si].isNil:
              id = self.subChunks[si].blocks[subIndex(pos)]
          if id == bed and self.blockEntities.getOrDefault(pos).isNil:
            let be = newBedBlockEntity(pos + self.min)
            be.color = 0xe
            be.setChanged()
            self.placeCallbacks(pos, BlockID(value: BlockID.AIR.value), BlockID(value: bed), nil, be)
          inc y
    if int32(self.dimension.getId()) == 2:
      let sky = cast[uint8](Biome.sky.id and 0xff)
      for i in 0 ..< 256:
        self.biomes[i] = sky

proc getLoadedFormat(self: LevelChunk): int32 {.impl: "levelchunk_getLoadedFormat".} =
  int32(self.loadedFormat)

proc applySeasonsPostProcess(self: LevelChunk, region: BlockSource): bool {.impl: "levelchunk_applySeasonsPostProcess".} =
  self.dimension.getSeasons()[].postProcess(self, region, self.position)
  for k, v in self.biomeStates.mpairs:
    v.snowLevel = cast[uint8](Biome.getBiome(int32(k)).getSnowAccumulationLayers() and 0xff)
  if int32(self.state) == 8:
    touch(self.dirtyCounters[0][])
  true

proc checkSeasonsPostProcessDirty(self: LevelChunk): bool {.impl: "levelchunk_checkSeasonsPostProcessDirty".} =
  if int32(self.dimension.getId()) == 0:
    for k, v in self.biomeStates.pairs:
      if int32(v.snowLevel) != Biome.getBiome(int32(k)).getSnowAccumulationLayers():
        return true
  false

proc getDimensionId(self: LevelChunk): DimensionId {.impl: "levelchunk_getDimensionId".} =
  self.dimension.getId()

proc key(self: LevelChunk): ChunkPos {.impl: "levelchunk_key".} =
  self.position

proc getLastTick(self: LevelChunk): Tick {.impl: "levelchunk_getLastTick".} =
  self.lastTick

proc getMin(self: LevelChunk): BlockPos {.impl: "levelchunk_getMin".} =
  self.min

proc getMax(self: LevelChunk): BlockPos {.impl: "levelchunk_getMax".} =
  self.max

proc isReadOnly(self: LevelChunk): bool {.impl: "levelchunk_isReadOnly".} =
  self.readOnly

proc getGenerator(self: LevelChunk): ChunkSource {.impl: "levelchunk_getGenerator".} =
  self.generator

proc countSubChunksAfterPrune(self: LevelChunk): int32 {.impl: "levelchunk_countSubChunksAfterPrune".} =
  let checkZero = self.defaultBrightness.sky.value == Brightness.MIN.value
  var i = int32(self.subChunkCount)
  while true:
    result = i
    i = i - 1
    if i < 0:
      return
    if not self.subChunks[i][].scanIsEmpty(checkZero):
      return

proc setGenerator(self: LevelChunk, generator: ChunkSource) {.impl: "levelchunk_setGenerator".} =
  self.generator = generator

proc getDimension(self: LevelChunk): Dimension {.impl: "levelchunk_getDimension".} =
  self.dimension

proc setFinalized(self: LevelChunk, finalized: LevelChunkFinalization) {.impl: "levelchunk_setFinalized".} =
  self.finalized = finalized

proc hasAnyBiomeStates(self: LevelChunk): bool {.impl: "levelchunk_hasAnyBiomeStates".} =
  self.biomeStates.len != 0

proc updateCachedData(self: LevelChunk, region: BlockSource) {.impl: "levelchunk_updateCachedData".} =
  if self.cachedDataState == 0:
    threadSpinLock(addr self.cachedDataLock)
    if self.cachedDataState == 0:
      var random: Random
      seedRandom(random, cast[uint32](self.min.y *% 0xef88b +% self.min.x *% 0x88f9fa +% self.min.z))
      FoliageColor.buildGrassColor(self.min, BlockPos(x: self.max.x + 1, y: self.max.y + 1, z: self.max.z + 1), region, random)
      self.cachedDataState = 2
    threadSpinUnlock(addr self.cachedDataLock)
