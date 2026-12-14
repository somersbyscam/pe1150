import gamemath
import api

const nbKey = "BlockSource"

func ffloor(f: float32): int32 =
  result = ftoi(f)
  if f < float32(result):
    result = result -% 1

func subIndex(c: ChunkBlockPos): int =
  (int(c.x) shl 8) or (int(c.z) shl 4) or (int(c.y) and 0xf)

proc construct(self: BlockSource, level: Level, dimension: Dimension, source: ChunkSource, publicSource: bool, allowUnpopulatedChunks: bool) {.impl: "blocksource_construct".} =
  self.ownerThread = threadSelf()
  self.allowUnpopulatedChunks = allowUnpopulatedChunks
  self.publicSource = publicSource
  self.level = level
  self.chunkSource = source
  self.dimension = dimension
  self.maxHeight = dimension.height
  self.lastChunk = nil
  self.tickQueue = nil
  self.defaultBrightness = dimension.defaultBrightness
  if publicSource:
    self.addListener(level)
    var i = 0
    while i < self.listeners.len:
      self.listeners[i].onSourceCreated(self)
      inc i

proc addListener(self: BlockSource, listener: BlockSourceListener) {.impl: "blocksource_addListener".} =
  if self.listeners.find(listener) < 0:
    self.listeners.add unowned(listener)

proc destruct(self: BlockSource) {.impl: "blocksource_destruct".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onSourceDestroyed(self)
    inc i

proc getLevel(self: BlockSource): Level {.impl: "blocksource_getLevel".} =
  self.level

proc getLevel2(self: BlockSource): Level {.impl: "blocksource_getLevel2".} =
  self.level

proc getChunkSource(self: BlockSource): ChunkSource {.impl: "blocksource_getChunkSource".} =
  self.chunkSource

proc checkBlockDestroyPermissions(self: BlockSource, entity: Entity, pos: BlockPos, item: ptr ItemInstance, generateParticle: bool): bool {.impl: "blocksource_checkBlockDestroyPermissions".} =
  let blk = Block.mBlocks[self.getBlockID(pos).value]
  if entity.isWorldBuilder():
    return true
  if blk.getIgnoresDestroyPermissions(entity, pos):
    return true
  var allowed: bool
  if not self.level.getAdventureSettings().immutableWorld:
    allowed = not entity.isAdventure()
  else:
    allowed = false
  if item != nil and entity.isAdventure():
    allowed = item[].canDestroy(blk)
  if not self.getBlockPermissions(pos, allowed):
    if not generateParticle:
      return false
  else:
    let ok = not blk.hasProperty(BlockProperty(0x10000000))
    if not generateParticle:
      return ok
    if ok:
      return ok
  self.level.denyEffect(Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32))
  false

proc getBlock(self: BlockSource, pos: BlockPos): Block {.impl: "blocksource_getBlock".} =
  Block.mBlocks[self.getBlockID(pos).value]

proc getBlockPermissions(self: BlockSource, pos: BlockPos, a1: bool): bool {.impl: "blocksource_getBlockPermissions".} =
  if pos.y < int32(self.maxHeight):
    if not self.hasBorderBlock(pos):
      var p = pos
      if p.y >= 0:
        while true:
          let blk = Block.mBlocks[self.getBlockID(p).value]
          if blk.getMaterial().isType(MaterialType(0x21)):
            return true
          if blk.getMaterial().isType(MaterialType(0x22)):
            return false
          let more = p.y > 0
          dec p.y
          if not more:
            break
      return a1
  false

proc checkBlockPermissions(self: BlockSource, entity: Entity, pos: BlockPos, face: int8, item: ptr ItemInstance, generateParticle: bool): bool {.impl: "blocksource_checkBlockPermissions".} =
  if entity.isWorldBuilder():
    return true
  var allowed: bool
  if not self.level.getAdventureSettings().immutableWorld:
    allowed = not entity.isAdventure()
  else:
    allowed = false
  if item != nil:
    if entity.isAdventure():
      allowed = item[].canPlaceOn(Block.mBlocks[self.getBlockID(pos).value])
  var p = pos
  if face < 6:
    p = pos.neighbor(face)
  result = self.getBlockPermissions(p, allowed)
  if not result and generateParticle:
    self.level.denyEffect(Vec3(x: float32(p.x) + 0.5'f32, y: float32(p.y) + 0.5'f32, z: float32(p.z) + 0.5'f32))

proc hasBorderBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_hasBorderBlock".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  chunk.getBorder(initChunkBlockPos(pos))

proc getLevelConst(self: BlockSource): Level {.impl: "blocksource_getLevelConst".} =
  self.level

proc getDimension(self: BlockSource): Dimension {.impl: "blocksource_getDimension".} =
  self.dimension

proc getDimension2(self: BlockSource): Dimension {.impl: "blocksource_getDimension2".} =
  self.dimension

proc getDimensionId(self: BlockSource): DimensionId {.impl: "blocksource_getDimensionId".} =
  self.dimension.getId()

proc getDimensionConst(self: BlockSource): Dimension {.impl: "blocksource_getDimensionConst".} =
  self.dimension

proc removeListener(self: BlockSource, listener: BlockSourceListener) {.impl: "blocksource_removeListener".} =
  let i = self.listeners.find(listener)
  if i >= 0:
    self.listeners.delete(i)

proc getChunk(self: BlockSource, x: int32, z: int32): LevelChunk {.impl: "blocksource_getChunk".} =
  self.getChunk(ChunkPos(x: x, z: z))

proc getChunk(self: BlockSource, pos: ChunkPos): LevelChunk {.impl: "blocksource_getChunkV2".} =
  if self.lastChunk != nil:
    let p = self.lastChunk.getPosition()
    if p.x == pos.x and p.z == pos.z:
      return self.lastChunk
  var chunk: LevelChunk
  if not self.allowUnpopulatedChunks:
    chunk = self.chunkSource.getAvailableChunk(pos)
  else:
    chunk = self.chunkSource.getGeneratedChunk(pos)
  if chunk != nil:
    self.lastChunk = chunk
    return chunk
  nil

proc getTickQueue(self: BlockSource, pos: BlockPos): ptr BlockTickingQueue {.impl: "blocksource_getTickQueue".} =
  if self.tickQueue != nil:
    return self.tickQueue
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return nil
  chunk.getTickQueue()

proc setTickingQueue(self: BlockSource, queue: var BlockTickingQueue) {.impl: "blocksource_setTickingQueue".} =
  self.tickQueue = addr queue

proc getWritableChunk(self: BlockSource, pos: ChunkPos): LevelChunk {.impl: "blocksource_getWritableChunk".} =
  let chunk = self.getChunk(pos)
  if chunk == nil:
    return nil
  if chunk.isReadOnly():
    return nil
  chunk

proc shouldFireEvents(self: BlockSource, chunk: LevelChunk): bool {.impl: "blocksource_shouldFireEvents".} =
  if not self.allowUnpopulatedChunks:
    uint8(int32(chunk.getState())) == 8
  else:
    false

proc hasBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_hasBlock".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  let p = chunk.getPosition()
  let inv = ChunkPos.INVALID
  if p.x == inv.x and p.z == inv.z:
    false
  else:
    not chunk.isReadOnly()

proc getChunkAt(self: BlockSource, pos: BlockPos): LevelChunk {.impl: "blocksource_getChunkAt".} =
  self.getChunk(initChunkPos(pos))

proc hasChunksAt(self: BlockSource, bounds: Bounds): bool {.impl: "blocksource_hasChunksAt".} =
  var x = bounds.min.x
  let total = bounds.volume
  var n = 0'i32
  while true:
    var z = bounds.min.z
    while true:
      while true:
        if total == n:
          return true
        if self.getChunk(ChunkPos(x: x, z: z)) == nil:
          return false
        inc n
        let more = x < bounds.max.x
        inc x
        if not more:
          break
      x = bounds.min.x
      let more = z < bounds.max.z
      inc z
      if not more:
        break

proc hasChunksAt(self: BlockSource, box: AABB): bool {.impl: "blocksource_hasChunksAtV2".} =
  let mn = initBlockPos(box.min.x, 0'f32, box.min.z)
  let mx = initBlockPos(box.max.x, 0'f32, box.max.z)
  let side = self.chunkSource.getChunkSide()
  let y0 = clamp(mn.y, 0'i32, 0xff'i32)
  let y1 = clamp(mx.y, 0'i32, 0xff'i32)
  let total = ((y1 div side + 1) - y0 div side) *% (((mx.z shr 4) + 1) - (mn.z shr 4)) *% (((mx.x shr 4) + 1) - (mn.x shr 4))
  var n = 0'i32
  while true:
    var z = mn.z shr 4
    while true:
      var x = mn.x shr 4
      while true:
        if total == n:
          return true
        if self.getChunk(ChunkPos(x: x, z: z)) == nil:
          return false
        inc n
        let more = x < (mx.x shr 4)
        inc x
        if not more:
          break
      let more = z < (mx.z shr 4)
      inc z
      if not more:
        break

proc hasChunksAt(self: BlockSource, pos: BlockPos, r: int32): bool {.impl: "blocksource_hasChunksAtV3".} =
  self.hasChunksAt(pos.x, pos.y, pos.z, r)

proc hasChunksAt(self: BlockSource, x: int32, y: int32, z: int32, r: int32): bool {.impl: "blocksource_hasChunksAtV4".} =
  discard self.chunkSource.getChunkSide()
  let x0 = (x -% r) shr 4
  let z0 = (z -% r) shr 4
  let x1 = (r +% x) shr 4
  let z1 = (r +% z) shr 4
  let total = ((x1 + 1) - x0) *% ((z1 + 1) - z0)
  var n = 0'i32
  while true:
    var cz = z0
    while true:
      var cx = x0
      while true:
        if total == n:
          return true
        if self.getChunk(ChunkPos(x: cx, z: cz)) == nil:
          return false
        inc n
        let more = cx < x1
        inc cx
        if not more:
          break
      let more = cz < z1
      inc cz
      if not more:
        break

proc hasChunksAt(self: BlockSource, min: BlockPos, max: BlockPos): bool {.impl: "blocksource_hasChunksAtV5".} =
  let side = self.chunkSource.getChunkSide()
  let y0 = clamp(min.y, 0'i32, 0xff'i32)
  let y1 = clamp(max.y, 0'i32, 0xff'i32)
  let total = ((y1 div side + 1) - y0 div side) *% (((max.z shr 4) + 1) - (min.z shr 4)) *% (((max.x shr 4) + 1) - (min.x shr 4))
  var n = 0'i32
  while true:
    var z = min.z shr 4
    while true:
      var x = min.x shr 4
      while true:
        if total == n:
          return true
        if self.getChunk(ChunkPos(x: x, z: z)) == nil:
          return false
        inc n
        let more = x < (max.x shr 4)
        inc x
        if not more:
          break
      let more = z < (max.z shr 4)
      inc z
      if not more:
        break

proc areChunksFullyLoaded(self: BlockSource, pos: BlockPos, r: int32): bool {.impl: "blocksource_areChunksFullyLoaded".} =
  let hi = pos.y +% r
  let side = self.chunkSource.getChunkSide()
  let x0 = (pos.x -% r) shr 4
  let y0 = clamp(pos.y -% r, 0'i32, 0xff'i32)
  let z0 = (pos.z -% r) shr 4
  let x1 = (pos.x +% r) shr 4
  let y1 = clamp(hi, 0'i32, 0xff'i32)
  let z1 = (pos.z +% r) shr 4
  let total = ((y1 div side + 1) - y0 div side) *% ((x1 + 1) - x0) *% ((z1 + 1) - z0)
  var n = 0'i32
  var cx = x0
  var cz = z0
  while true:
    if total == n:
      return true
    let chunk = self.getChunk(ChunkPos(x: cx, z: cz))
    if chunk == nil:
      return false
    if not chunk.isOnLoadedDone():
      return false
    inc n
    let wrapX = x1 <= cx
    inc cx
    if wrapX:
      let wrapZ = z1 <= cz
      inc cz
      if wrapZ:
        cz = z0
      cx = x0

proc getBlockID(self: BlockSource, pos: BlockPos): BlockID {.impl: "blocksource_getBlockID".} =
  if pos.y < 0 or int32(self.maxHeight) <= pos.y:
    return BlockID.AIR
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk != nil:
    let c = initChunkBlockPos(pos)
    let y = int32(c.y)
    if uint32(y shr 4) < chunk.subChunkCount:
      let sub = chunk.subChunks[y shr 4]
      if sub != nil:
        return BlockID(value: sub.blocks[subIndex(c)])
  BlockID.AIR

proc getData(self: BlockSource, pos: BlockPos): uint8 {.impl: "blocksource_getData".} =
  if pos.y < 0:
    return 0
  if int32(self.maxHeight) <= pos.y:
    return 0
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return 0
  let c = initChunkBlockPos(pos)
  let y = int32(c.y)
  if uint32(y shr 4) < chunk.subChunkCount:
    let sub = chunk.subChunks[y shr 4]
    if sub == nil:
      return 0
    let i = subIndex(c)
    let b = sub.data[i shr 1]
    if (i and 1) == 0:
      b and 0xf
    else:
      b shr 4
  else:
    0

proc getBlockAndData(self: BlockSource, pos: BlockPos): FullBlock {.impl: "blocksource_getBlockAndData".} =
  if pos.y < 0 or int32(self.maxHeight) <= pos.y:
    return FullBlock(id: BlockID(value: 0), data: 0)
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return FullBlock(id: BlockID(value: 0), data: 0)
  let c = initChunkBlockPos(pos)
  let y = int32(c.y)
  if uint32(y shr 4) < chunk.subChunkCount:
    let sub = chunk.subChunks[y shr 4]
    if sub == nil:
      return FullBlock(id: BlockID.AIR, data: 0)
    let i = subIndex(c)
    let b = sub.data[i shr 1]
    FullBlock(id: BlockID(value: sub.blocks[i]), data: (if (i and 1) == 0: b and 0xf else: b shr 4))
  else:
    FullBlock.AIR

proc setExtraData(self: BlockSource, pos: BlockPos, data: uint16): bool {.impl: "blocksource_setExtraData".} =
  if pos.y < 0:
    return false
  if int32(self.maxHeight) <= pos.y:
    return false
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  if chunk.setBlockExtraData(initChunkBlockPos(pos), data) and self.shouldFireEvents(chunk):
    self.level.broadcastLevelEvent(LevelEvent(4000), Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), int32(data), nil)
  true

proc getExtraData(self: BlockSource, pos: BlockPos): uint16 {.impl: "blocksource_getExtraData".} =
  if pos.y < 0:
    return 0
  if int32(self.maxHeight) <= pos.y:
    return 0
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return 0
  chunk.getBlockExtraData(initChunkBlockPos(pos))

proc setBorderBlock(self: BlockSource, pos: BlockPos, val: bool) {.impl: "blocksource_setBorderBlock".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return
  chunk.setBorder(initChunkBlockPos(pos), val)

proc getAllocatedHeightAt(self: BlockSource, pos: BlockPos): int16 {.impl: "blocksource_getAllocatedHeightAt".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return 0
  cast[int16](uint16((chunk.subChunkCount shl 4) and 0xffff))

proc getLightColor(self: BlockSource, pos: BlockPos, minBlockLight: Brightness): BrightnessPair {.impl: "blocksource_getLightColor".} =
  result = self.defaultBrightness
  if pos.y >= 0 and pos.y < int32(self.maxHeight):
    let chunk = self.getChunk(initChunkPos(pos))
    if chunk != nil:
      result = chunk.getBrightness(initChunkBlockPos(pos))
  if not (minBlockLight.value <= result.blk.value):
    result.blk = minBlockLight

proc getBrightnessPair(self: BlockSource, pos: BlockPos): BrightnessPair {.impl: "blocksource_getBrightnessPair".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk != nil:
    return chunk.getBrightness(initChunkBlockPos(pos))
  self.defaultBrightness

proc getBrightness(self: BlockSource, pos: BlockPos): float32 {.impl: "blocksource_getBrightness".} =
  let b = self.getRawBrightness(pos, true)
  self.dimension.getBrightnessRamp()[][b.value]

proc getRawBrightness(self: BlockSource, pos: BlockPos, propagate: bool): Brightness {.impl: "blocksource_getRawBrightness".} =
  let id = self.getBlockID(pos).value
  let mx = Brightness.MAX.value
  if Block.mLightBlock[id].value == mx:
    return Brightness(value: Brightness.MIN.value)
  if not propagate or (id != Block.mStoneSlab.blockId.value and id != Block.mFarmland.blockId.value and id != Block.mWoodenSlab.blockId.value):
    if pos.y < 0:
      return Brightness(value: Brightness.MIN.value)
    elif pos.y < int32(self.maxHeight):
      let chunk = self.getChunk(initChunkPos(pos))
      if chunk != nil:
        return chunk.getRawBrightness(initChunkBlockPos(pos), self.getSkyDarken())
      return Brightness(value: mx)
    else:
      let darken = self.getSkyDarken().value
      let v = mx - darken
      if mx < v:
        return Brightness(value: Brightness.MIN.value)
      return Brightness(value: v)
  var best = self.getRawBrightness(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), false).value
  var o = self.getRawBrightness(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), false).value
  if not (o <= best):
    best = o
  o = self.getRawBrightness(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), false).value
  if not (o <= best):
    best = o
  o = self.getRawBrightness(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), false).value
  if not (o <= best):
    best = o
  o = self.getRawBrightness(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), false).value
  if not (o <= best):
    best = o
  Brightness(value: best)

proc getSkyDarken(self: BlockSource): Brightness {.impl: "blocksource_getSkyDarken".} =
  if not self.publicSource:
    Brightness(value: Brightness.MIN.value)
  else:
    self.dimension.getSkyDarken()

proc getAboveTopSolidBlock(self: BlockSource, pos: BlockPos, a1: bool, a2: bool): int16 {.impl: "blocksource_getAboveTopSolidBlock".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk != nil:
    let c = initChunkBlockPos(pos)
    let sky = self.dimension.showSky()
    return cast[int16](uint16(chunk.getAboveTopSolidBlock(c, sky, a1, a2) and 0xffff))
  self.dimension.height

proc canSeeSky(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_canSeeSky".} =
  if pos.y < int32(self.maxHeight):
    if pos.y < 0:
      return false
    let chunk = self.getChunk(initChunkPos(pos))
    if chunk == nil:
      return true
    return chunk.isSkyLit(initChunkBlockPos(pos))
  true

proc getMaterial(self: BlockSource, pos: BlockPos): Material {.impl: "blocksource_getMaterial".} =
  Block.mBlocks[self.getBlockID(pos).value].getMaterial()

proc getHeightmap(self: BlockSource, pos: BlockPos): int16 {.impl: "blocksource_getHeightmap".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return 0
  chunk.getHeightmap(initChunkBlockPos(pos))

proc getHeightmapPos(self: BlockSource, pos: BlockPos): BlockPos {.impl: "blocksource_getHeightmapPos".} =
  BlockPos(x: pos.x, y: int32(self.getHeightmap(pos)), z: pos.z)

proc isSolidBlockingBlock(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_isSolidBlockingBlock".} =
  self.isSolidBlockingBlock(BlockPos(x: x, y: y, z: z))

proc isSolidBlockingBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isSolidBlockingBlockV2".} =
  let blk = Block.mBlocks[self.getBlockID(pos).value]
  if not blk.getMaterial().isSolidBlocking():
    false
  elif blk.hasProperty(BlockProperty(0x200000)):
    true
  else:
    blk.hasProperty(BlockProperty(0x100000))

proc isConsideredSolidBlock(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_isConsideredSolidBlock".} =
  Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].isSolid()

proc isConsideredSolidBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isConsideredSolidBlockV2".} =
  Block.mBlocks[self.getBlockID(pos).value].isSolid()

proc mayPlace(self: BlockSource, id: BlockID, pos: BlockPos, face: int8, placer: Entity, ignoreEntities: bool, ignoreEntity: Entity): bool {.impl: "blocksource_mayPlace".} =
  let old = Block.mBlocks[self.getBlockID(pos).value]
  let blk = Block.mBlocks[id.value]
  var buf = initAABB()
  var data = 0'u8
  if placer != nil:
    data = uint8(blk.getPlacementDataValue(placer, pos, face, Vec3.ZERO, 0) and 0xff)
  var shape: AABB
  if not ignoreEntities:
    shape = blk.getAABB(self, pos, buf, int32(data), false, 0)
  else:
    shape = AABB.EMPTY
  if pos.y >= 0 and pos.y < int32(self.maxHeight):
    if not shape.isEmpty():
      let list = self.getEntities(ignoreEntity, shape)
      var i = 0
      while i < list[].len:
        let e = list[][i]
        if not e.isRemoved() and e.unk1d8:
          return false
        inc i
    let over = old.canBeBuiltOver(self, pos)
    var replaceable = true
    if not old.hasProperty(BlockProperty(0x2008)):
      if blk.blockId.value == Block.mTopSnow.blockId.value:
        replaceable = TopSnowBlock.checkIsRecoverableBlock(old.blockId)
      else:
        replaceable = false
    if (over or replaceable) and BlockID.AIR.value < id.value and blk.mayPlace(self, pos, face):
      return true
  false

proc isUnobstructedByEntities(self: BlockSource, box: AABB, ignore: Entity): bool {.impl: "blocksource_isUnobstructedByEntities".} =
  let list = self.getEntities(ignore, box)
  var i = 0
  while i < list[].len:
    let e = list[][i]
    if not e.isRemoved() and e.unk1d8:
      return false
    inc i
  true

proc getMobsAt(self: BlockSource, kind: EntityType, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "blocksource_getMobsAt".} =
  self.chunkSource.getMobsAt(self, kind, pos)

proc setBlock(self: BlockSource, x: int32, y: int32, z: int32, id: BlockID, flags: int32): bool {.impl: "blocksource_setBlock".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), FullBlock(id: id, data: 0), flags, nil, nil)

proc setBlockAndData(self: BlockSource, pos: BlockPos, blk: FullBlock, flags: int32, placer: Entity): bool {.impl: "blocksource_setBlockAndData".} =
  self.setBlockAndData(pos, blk, flags, placer, nil)

proc setBlock(self: BlockSource, pos: BlockPos, id: BlockID, flags: int32): bool {.impl: "blocksource_setBlockV2".} =
  self.setBlockAndData(pos, FullBlock(id: id, data: 0), flags, nil, nil)

proc neighborChanged(self: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "blocksource_neighborChanged".} =
  if not self.level.isClientSide():
    let blk = Block.mBlocks[self.getBlockID(pos).value]
    if not blk.isType(Block.mAir):
      let q = self.getTickQueue(pos)
      if q != nil:
        if q[].isInstaticking() and not blk.canInstatick():
          return
        blk.neighborChanged(self, pos, neighborPos)

proc updateNeighborsAt(self: BlockSource, pos: BlockPos) {.impl: "blocksource_updateNeighborsAt".} =
  self.neighborChanged(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), pos)
  self.neighborChanged(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), pos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), pos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), pos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), pos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), pos)

proc updateNeighborsAt(self: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "blocksource_updateNeighborsAtV2".} =
  self.neighborChanged(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), neighborPos)
  self.neighborChanged(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), neighborPos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), neighborPos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), neighborPos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), neighborPos)
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), neighborPos)

proc updateNeighborsAtExceptFromFacing(self: BlockSource, pos: BlockPos, neighborPos: BlockPos, face: int32) {.impl: "blocksource_updateNeighborsAtExceptFromFacing".} =
  if face != 4:
    self.neighborChanged(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), neighborPos)
  if face != 5:
    self.neighborChanged(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), neighborPos)
  if face != 0:
    self.neighborChanged(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), neighborPos)
  if face != 1:
    self.neighborChanged(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), neighborPos)
  if face != 2:
    self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), neighborPos)
  if face == 3:
    return
  self.neighborChanged(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), neighborPos)

proc blockChanged(self: BlockSource, pos: BlockPos, blk: FullBlock, old: FullBlock, flags: int32, placer: Entity) {.impl: "blocksource_blockChanged".} =
  if (flags and 1) != 0:
    self.updateNeighborsAt(pos)
  let cur = self.getBlockAndData(pos)
  if (flags and 2) != 0 and ((flags and 0x10) != 0 or cur != old):
    let client = self.level.isClientSide()
    if (flags and 4) == 0 or not client:
      var i = 0
      while i < self.listeners.len:
        self.listeners[i].onBlockChanged(self, pos, blk, old, flags, placer)
        inc i

proc fireBlockChanged(self: BlockSource, pos: BlockPos, blk: FullBlock, old: FullBlock, flags: int32, placer: Entity) {.impl: "blocksource_fireBlockChanged".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onBlockChanged(self, pos, blk, old, flags, placer)
    inc i

proc setBlockAndData(self: BlockSource, pos: BlockPos, blk: FullBlock, flags: int32, placer: Entity, blockEntity: BlockEntity): bool {.impl: "blocksource_setBlockAndDataV2".} =
  if pos.y < 0:
    return false
  if pos.y >= int32(self.maxHeight):
    return false
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  if chunk.isReadOnly():
    return false
  let fire = self.shouldFireEvents(chunk)
  let old = chunk.setBlockAndData(initChunkBlockPos(pos), blk, (if fire: self else: nil), blockEntity)
  let c = initChunkBlockPos(pos)
  let y = int32(c.y)
  var cur: FullBlock
  if uint32(y shr 4) < chunk.subChunkCount:
    let sub = chunk.subChunks[y shr 4]
    if sub == nil:
      cur = FullBlock(id: BlockID.AIR, data: 0)
    else:
      let i = subIndex(c)
      let b = sub.data[i shr 1]
      cur = FullBlock(id: BlockID(value: sub.blocks[i]), data: (if (i and 1) == 0: b and 0xf else: b shr 4))
  else:
    cur = FullBlock.AIR
  var becameAir = false
  if blk.id.value == Block.mPumpkin.blockId.value or blk.id.value == Block.mLitPumpkin.blockId.value:
    becameAir = cur.id.value == BlockID.AIR.value and cur.data == 0
  if (flags and 0x10) != 0 or (old != cur and fire):
    self.blockChanged(pos, cur, old, flags, placer)
  if old.id.value == cur.id.value:
    becameAir or old.data != cur.data
  else:
    true

proc setBlockAndData(self: BlockSource, pos: BlockPos, id: BlockID, data: uint8, flags: int32, placer: Entity): bool {.impl: "blocksource_setBlockAndDataV3".} =
  self.setBlockAndData(pos, FullBlock(id: id, data: data), flags, placer, nil)

proc setBlockAndData(self: BlockSource, x: int32, y: int32, z: int32, id: BlockID, data: uint8, flags: int32): bool {.impl: "blocksource_setBlockAndDataV4".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), FullBlock(id: id, data: data), flags, nil, nil)

proc setBlockAndData(self: BlockSource, x: int32, y: int32, z: int32, blk: FullBlock, flags: int32): bool {.impl: "blocksource_setBlockAndDataV5".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), blk, flags, nil, nil)

proc setBlockNoUpdate(self: BlockSource, x: int32, y: int32, z: int32, id: BlockID): bool {.impl: "blocksource_setBlockNoUpdate".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), FullBlock(id: id, data: 0), 4, nil, nil)

proc setBlockAndDataNoUpdate(self: BlockSource, x: int32, y: int32, z: int32, blk: FullBlock): bool {.impl: "blocksource_setBlockAndDataNoUpdate".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), blk, 4, nil, nil)

proc removeBlock(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_removeBlock".} =
  self.setBlockAndData(BlockPos(x: x, y: y, z: z), FullBlock(id: BlockID(value: 0), data: 0), 3, nil, nil)

proc removeBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_removeBlockV2".} =
  self.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil, nil)

proc getBlockEntity(self: BlockSource, pos: BlockPos): BlockEntity {.impl: "blocksource_getBlockEntity".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return nil
  chunk.getBlockEntity(initChunkBlockPos(pos))

proc removeBlockEntity(self: BlockSource, pos: BlockPos): BlockEntity {.impl: "blocksource_removeBlockEntity".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk != nil:
    return chunk.removeBlockEntity(pos)
  nil

proc blockEvent(self: BlockSource, x: int32, y: int32, z: int32, b0: int32, b1: int32) {.impl: "blocksource_blockEvent".} =
  let id = self.getBlockID(BlockPos(x: x, y: y, z: z)).value
  if id != 0:
    Block.mBlocks[id].triggerEvent(self, BlockPos(x: x, y: y, z: z), b0, b1)
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onBlockEvent(self, x, y, z, b0, b1)
    inc i

proc getBlockID(self: BlockSource, x: int32, y: int32, z: int32): BlockID {.impl: "blocksource_getBlockIDV2".} =
  self.getBlockID(BlockPos(x: x, y: y, z: z))

proc fireBlockEvent(self: BlockSource, x: int32, y: int32, z: int32, b0: int32, b1: int32) {.impl: "blocksource_fireBlockEvent".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onBlockEvent(self, x, y, z, b0, b1)
    inc i

proc blockEvent(self: BlockSource, pos: BlockPos, b0: int32, b1: int32) {.impl: "blocksource_blockEventV2".} =
  let x = pos.x
  let y = pos.y
  let z = pos.z
  let id = self.getBlockID(BlockPos(x: x, y: y, z: z)).value
  if id != 0:
    Block.mBlocks[id].triggerEvent(self, BlockPos(x: x, y: y, z: z), b0, b1)
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onBlockEvent(self, x, y, z, b0, b1)
    inc i

proc getEntities(self: BlockSource, ignore: Entity, box: AABB): ptr seq[Unowned[Entity]] {.impl: "blocksource_getEntities".} =
  self.tempEntityList.setLen(0)
  if not self.level.isClientSide():
    var x = ffloor((box.min.x + -2.0'f32) * 0.0625'f32)
    let x1 = ffloor((box.max.x + 2.0'f32) * 0.0625'f32) +% 1
    if x != x1:
      let z0 = ffloor((-2.0'f32 + box.min.z) * 0.0625'f32)
      let z1 = ffloor((2.0'f32 + box.max.z) * 0.0625'f32) +% 1
      if z0 != z1:
        while true:
          var z = z0
          while true:
            let chunk = self.getChunk(ChunkPos(x: x, z: z))
            if chunk != nil:
              chunk.getEntities(ignore, box, self.tempEntityList)
            inc z
            if z1 == z:
              break
          inc x
          if x == x1:
            break
  else:
    let map = self.dimension.getEntityIdMap()
    for e in map[].values:
      if e != ignore and e.aabb.intersects(box):
        self.tempEntityList.add unowned(e)
  let me {.cursor.} = self
  self.dimension.forEachPlayer(proc (p: Player): bool {.closure, raises: [].} =
    if Entity(p) != ignore:
      if p.intersects(box.min, box.max):
        me.tempEntityList.add unowned(Entity(p))
    true)
  addr self.tempEntityList

proc getEntities(self: BlockSource, kind: EntityType, box: AABB, ignore: Entity): ptr seq[Unowned[Entity]] {.impl: "blocksource_getEntitiesV2".} =
  self.tempEntityList.setLen(0)
  let mn = initBlockPos(box.min)
  let mx = initBlockPos(box.max)
  if self.level.isClientSide():
    let map = self.dimension.getEntityIdMap()
    for e in map[].values:
      if e != ignore and EntityClassTree.isInstanceOf(e, kind) and e.aabb.intersectsInner(box):
        self.tempEntityList.add unowned(e)
  else:
    let x0 = mn.x shr 4
    let z0 = mn.z shr 4
    let total = ((1 - z0) + (mx.z shr 4)) *% ((1 - x0) + (mx.x shr 4))
    var n = 0'i32
    var cx = x0
    var cz = z0
    while total != n:
      let chunk = self.getChunk(ChunkPos(x: cx, z: cz))
      if chunk != nil:
        let list = addr chunk.getEntities()
        for e in list[]:
          if e != ignore and EntityClassTree.isInstanceOf(e, kind) and e.aabb.intersectsInner(box):
            self.tempEntityList.add unowned(e)
      inc n
      let wrapX = (mx.x shr 4) <= cx
      inc cx
      if wrapX:
        let wrapZ = (mx.z shr 4) <= cz
        inc cz
        if wrapZ:
          cz = z0
        cx = x0
  if EntityClassTree.isTypeInstanceOf(EntityType(0x13f), kind):
    let me {.cursor.} = self
    self.dimension.forEachPlayer(proc (p: Player): bool {.closure, raises: [].} =
      if Entity(p) != ignore:
        if p.intersects(box.min, box.max):
          me.tempEntityList.add unowned(Entity(p))
      true)
  addr self.tempEntityList

proc getEntities2(self: BlockSource, kind: EntityType, box: AABB, a2: bool): ptr seq[Unowned[Entity]] {.impl: "blocksource_getEntities2".} =
  self.tempEntityList.setLen(0)
  var x = ffloor((box.min.x + -2.0'f32) * 0.0625'f32)
  let x1 = ffloor((box.max.x + 2.0'f32) * 0.0625'f32)
  let z0 = ffloor((-2.0'f32 + box.min.z) * 0.0625'f32)
  let z1 = ffloor((2.0'f32 + box.max.z) * 0.0625'f32)
  if x <= x1 and z0 <= z1:
    while true:
      var z = z0 -% 1
      while true:
        inc z
        let chunk = self.getChunk(ChunkPos(x: x, z: z))
        if chunk != nil:
          chunk.getEntities(kind, box, self.tempEntityList, a2)
        if not (z < z1):
          break
      let more = x < x1
      inc x
      if not more:
        break
  if EntityClassTree.isTypeInstanceOf(EntityType(0x13f), kind):
    discard self.dimension.getId()
    let me {.cursor.} = self
    self.dimension.forEachPlayer(proc (p: Player): bool {.closure, raises: [].} =
      if p.aabb.intersects(box):
        me.tempEntityList.add unowned(Entity(p))
      true)
  addr self.tempEntityList

proc getNearestEntityOfType(self: BlockSource, ignore: Entity, box: AABB, kind: EntityType): Entity {.impl: "blocksource_getNearestEntityOfType".} =
  let list = self.getEntities(kind, box, ignore)
  var best = 3.4028234663852886e+38'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    let d = e.distanceToSqr(ignore)
    if not (d > best):
      result = e
      best = d
    inc i

proc getNearestEntityOfType(self: BlockSource, ignore: Entity, pos: Vec3, maxDist: float32, kind: EntityType): Entity {.impl: "blocksource_getNearestEntityOfTypeV2".} =
  let box = initAABB(pos, pos).grow(Vec3(x: maxDist, y: maxDist, z: maxDist))
  let list = self.getEntities(kind, box, ignore)
  var best = -1.0'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    let d = e.distanceToSqr(pos)
    if not (d >= best) or not (best >= 0'f32):
      best = d
      result = e
    inc i

proc getNearestEntityNotOfType(self: BlockSource, ignore: Entity, pos: Vec3, maxDist: float32, kind: EntityType): Entity {.impl: "blocksource_getNearestEntityNotOfType".} =
  let box = initAABB(pos, pos).grow(Vec3(x: maxDist, y: maxDist, z: maxDist))
  let list = self.getEntities(EntityType(0x100), box, ignore)
  var best = -1.0'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    if not EntityClassTree.isInstanceOf(e, kind):
      let d = e.distanceToSqr(pos)
      if not (d >= best) or result == nil:
        best = d
        result = e
    inc i

proc fetchAABBs(self: BlockSource, box: AABB, withUnloadedChunks: bool): ptr seq[AABB] {.impl: "blocksource_fetchAABBs".} =
  self.tempCubeList.setLen(0)
  var b = box
  if withUnloadedChunks:
    self.addUnloadedChunksAABBs(b)
  if b.max.y < 0'f32:
    self.addVoidFloor(b)
  var x = ffloor(b.min.x)
  let x1 = ffloor(b.max.x + 1.0'f32) +% 1
  if x != x1:
    while true:
      var z = ffloor(b.min.z)
      let z1 = ffloor(b.max.z + 1.0'f32) +% 1
      while z != z1:
        if self.hasBlock(BlockPos(x: x, y: int32(self.maxHeight) div 2, z: z)):
          var y = ffloor(b.min.y + -1.0'f32)
          let y1 = ffloor(b.max.y) +% 1
          if y != y1:
            while true:
              let id = self.getBlockID(BlockPos(x: x, y: y, z: z)).value
              Block.mBlocks[id].addAABBs(self, BlockPos(x: x, y: y, z: z), addr b, self.tempCubeList)
              inc y
              if y1 == y:
                break
        inc z
      inc x
      if x == x1:
        break
  addr self.tempCubeList

proc addUnloadedChunksAABBs(self: BlockSource, box: AABB) {.impl: "blocksource_addUnloadedChunksAABBs".} =
  let mn = initBlockPos(box.min)
  let mx = initBlockPos(box.max)
  let x0 = (mn.x -% 0x10) shr 4
  let z0 = (mn.z -% 0x10) shr 4
  let x1 = (mx.x +% 0x20) shr 4
  let z1 = (mx.z +% 0x20) shr 4
  let total = ((1 - z0) + z1) *% ((1 - x0) + x1)
  var n = 0'i32
  var cz = z0
  while true:
    var cx = x0
    while true:
      if total == n:
        return
      let cp = ChunkPos(x: cx, z: cz)
      if self.getChunk(cp) == nil:
        self.tempCubeList.add self.generateUnloadedChunkAABB(cp)
      inc n
      let more = cx < x1
      inc cx
      if not more:
        break
    let wrap = z1 <= cz
    inc cz
    if wrap:
      cz = z0

proc addVoidFloor(self: BlockSource, box: AABB) {.impl: "blocksource_addVoidFloor".} =
  var b: AABB
  b.min = Vec3(x: box.min.x, y: cast[float32](0xff7fffff'u32), z: box.min.z)
  b.max = Vec3(x: box.max.x, y: -40.0'f32, z: box.max.z)
  b.empty = box.empty
  self.tempCubeList.add b

proc hasBlock(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_hasBlockV2".} =
  self.hasBlock(BlockPos(x: x, y: y, z: z))

proc fetchBorderBlockAABBs(self: BlockSource, box: AABB): ptr seq[AABB] {.impl: "blocksource_fetchBorderBlockAABBs".} =
  addr self.tempCubeList

proc fetchBorderBlockCollisions(self: BlockSource, region: BlockSource, box: AABB, entity: Entity): ptr seq[AABB] {.impl: "blocksource_fetchBorderBlockCollisions".} =
  if entity == nil or not entity.isWorldBuilder():
    let center = box.getCenter()
    var b = box
    let lo = floor(-1.0'f32 + center.y)
    let hi = ceil(center.y + 1.0'f32)
    var x = ffloor(b.min.x)
    let x1 = ffloor(b.max.x + 1.0'f32) +% 1
    if x != x1:
      while true:
        var z = ffloor(b.min.z)
        let z1 = ffloor(b.max.z + 1.0'f32) +% 1
        while z != z1:
          if self.hasBorderBlock(BlockPos(x: x, y: 0, z: z)):
            if ftoi(lo) < ftoi(hi):
              let border = Block.mBorder
              var y = ftoi(lo)
              while true:
                discard border.addCollisionShapes(region, BlockPos(x: x, y: y, z: z), addr b, self.tempCubeList, entity)
                inc y
                if ftoi(hi) == y:
                  break
          inc z
        inc x
        if x == x1:
          break
  addr self.tempCubeList

proc fetchCollisionShapes(self: BlockSource, region: BlockSource, box: AABB, a2: ptr float32, withUnloadedChunks: bool, entity: Entity): ptr seq[AABB] {.impl: "blocksource_fetchCollisionShapes".} =
  self.tempCubeList.setLen(0)
  var b = box
  if withUnloadedChunks:
    self.addUnloadedChunksAABBs(b)
  if b.max.y < 0'f32:
    self.addVoidFloor(b)
  if a2 != nil:
    a2[] = 0'f32
  var x = ffloor(b.min.x)
  let x1 = ffloor(b.max.x + 1.0'f32) +% 1
  if x != x1:
    var bestY = 0x7fffffff'i32
    while true:
      var z = ffloor(b.min.z)
      let z1 = ffloor(b.max.z + 1.0'f32) +% 1
      while z != z1:
        var y = ffloor(b.min.y + -1.0'f32)
        let y1 = ffloor(b.max.y + 1.0'f32) +% 1
        if y != y1:
          while true:
            let blk = Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value]
            let added = blk.addCollisionShapes(region, BlockPos(x: x, y: y, z: z), addr b, self.tempCubeList, entity)
            if a2 != nil and added:
              let t = blk.getThickness()
              if y < bestY and zfNe(t, 0'f32):
                a2[] = t
                bestY = y
            inc y
            if y1 == y:
              break
        inc z
      inc x
      if x == x1:
        break
  discard self.fetchBorderBlockCollisions(region, box, entity)
  addr self.tempCubeList

proc containsAnyLiquid(self: BlockSource, box: AABB): bool {.impl: "blocksource_containsAnyLiquid".} =
  let b = box.flooredCeiledCopy()
  var x = ftoi(b.min.x)
  while x != ftoi(b.max.x):
    var z = ftoi(b.min.z)
    while z != ftoi(b.max.z):
      var y = ftoi(b.min.y)
      while y != ftoi(b.max.y):
        if Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].getMaterial().isLiquid():
          return true
        inc y
      inc z
    inc x
  false

proc containsAnySolidBlocking(self: BlockSource, box: AABB): bool {.impl: "blocksource_containsAnySolidBlocking".} =
  let b = box.flooredCeiledCopy()
  var x = ftoi(b.min.x)
  while x != ftoi(b.max.x):
    var z = ftoi(b.min.z)
    while z != ftoi(b.max.z):
      var y = ftoi(b.min.y)
      while y != ftoi(b.max.y):
        if Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].getMaterial().isSolidBlocking():
          return true
        inc y
      inc z
    inc x
  false

proc containsAny(self: BlockSource, min: BlockPos, max: BlockPos): bool {.impl: "blocksource_containsAny".} =
  var x = min.x
  while x < max.x:
    var z = min.z
    while z < max.z:
      var y = min.y
      while y < max.y:
        if self.getBlockID(BlockPos(x: x, y: y, z: z)).value != BlockID.AIR.value:
          return true
        inc y
      inc z
    inc x
  false

proc containsFireBlock(self: BlockSource, box: AABB): bool {.impl: "blocksource_containsFireBlock".} =
  let b = box.flooredCeiledCopy()
  if self.hasChunksAt(b):
    var x = ftoi(b.min.x)
    while x != ftoi(b.max.x):
      var z = ftoi(b.min.z)
      while z != ftoi(b.max.z):
        var y = ftoi(b.min.y)
        while y != ftoi(b.max.y):
          if Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].getMaterial().isSuperHot():
            return true
          inc y
        inc z
      inc x
  false

proc getMaterial(self: BlockSource, x: int32, y: int32, z: int32): Material {.impl: "blocksource_getMaterialV2".} =
  Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].getMaterial()

proc containsMagmaBlock(self: BlockSource, box: AABB): bool {.impl: "blocksource_containsMagmaBlock".} =
  let b = box.flooredCeiledCopy()
  if self.hasChunksAt(b):
    var x = ftoi(b.min.x)
    while x != ftoi(b.max.x):
      var z = ftoi(b.min.z)
      while z != ftoi(b.max.z):
        var y = ftoi(b.min.y)
        while y != ftoi(b.max.y):
          if Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].isType(Block.mMagmaBlock):
            return true
          inc y
        inc z
      inc x
  false

proc getBlock(self: BlockSource, x: int32, y: int32, z: int32): Block {.impl: "blocksource_getBlockV2".} =
  Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value]

proc containsMaterial(self: BlockSource, box: AABB, material: MaterialType): bool {.impl: "blocksource_containsMaterial".} =
  var x = ffloor(box.min.x)
  let x1 = ffloor(box.max.x + 1.0'f32)
  if x < x1:
    let y0 = ffloor(box.min.y)
    let y1 = ffloor(box.max.y + 1.0'f32)
    if y0 < y1:
      let z0 = ffloor(box.min.z)
      let z1 = ffloor(1.0'f32 + box.max.z)
      while true:
        if z0 < z1:
          var y = y0
          while y < y1:
            var z = z0
            while z < z1:
              if Block.mBlocks[self.getBlockID(BlockPos(x: x, y: y, z: z)).value].getMaterial().isType(material):
                return true
              inc z
            inc y
        inc x
        if not (x < x1):
          break
  false

proc containsLiquid(self: BlockSource, box: AABB, material: MaterialType): bool {.impl: "blocksource_containsLiquid".} =
  var x = ffloor(box.min.x)
  let x1 = ffloor(box.max.x + 1.0'f32)
  if x < x1:
    let y0 = ffloor(box.min.y)
    let y1 = ffloor(box.max.y + 1.0'f32)
    let z0 = ffloor(box.min.z)
    let z1 = ffloor(box.max.z + 1.0'f32)
    while true:
      if z0 < z1 and y0 < y1:
        var y = y0
        while true:
          var z = z0
          while true:
            let p = BlockPos(x: x, y: y, z: z)
            if Block.mBlocks[self.getBlockID(p).value].getMaterial().isType(material):
              let d = self.getData(p)
              var h = float32(y + 1)
              if d < 8:
                h = float32(d) * -0.125'f32 + (float32(y) + 1.0'f32)
              if h >= box.min.y:
                return true
            inc z
            if not (z < z1):
              break
          inc y
          if not (y < y1):
            break
      inc x
      if not (x < x1):
        break
  false

proc getData(self: BlockSource, x: int32, y: int32, z: int32): uint8 {.impl: "blocksource_getDataV2".} =
  self.getData(BlockPos(x: x, y: y, z: z))

proc clip(self: BlockSource, a: Vec3, b: Vec3, liquid: bool, solidOnly: bool, maxDist: int32, a5: bool): HitResult {.impl: "blocksource_clip".} =
  if a.isNan() or b.isNan():
    return initHitResult(b)
  var A = a
  let B = b
  var endX = ftoi(B.x)
  var endY = ftoi(B.y)
  var endZ = ftoi(B.z)
  var x = ffloor(A.x)
  var y = ffloor(A.y)
  var z = ffloor(A.z)
  var liquid = liquid
  var liquidHit = initHitResult()
  var hasLiquidHit = false
  var startMat: Material = nil
  block start:
    let p0 = BlockPos(x: x, y: y, z: z)
    let fb = self.getBlockAndData(p0)
    let blk = Block.mBlocks[fb.id.value]
    var buf = initAABB()
    if blk == nil:
      break start
    if blk.getMaterial().isLiquid():
      startMat = blk.getMaterial()
      liquidHit = blk.clip(self, p0, A, B, false, 0)
      hasLiquidHit = true
      liquid = false
      break start
    if solidOnly:
      if blk.getAABB(self, p0, buf, 0, false, 0).isEmpty():
        break start
    if blk.mayPick(self, int32(fb.data), liquid):
      result = blk.clip(self, p0, A, B, false, 0)
      result.isHitLiquid = false
      if (uint32(ord(result.kind)) and 0xfffffffe'u32) != 2:
        return
  var miss = initHitResult(b)
  if maxDist != 0:
    if B.x < float32(endX): endX = endX -% 1
    if B.y < float32(endY): endY = endY -% 1
    if B.z < float32(endZ): endZ = endZ -% 1
    var count = maxDist
    while true:
      if A.isNan():
        miss = initHitResult(B)
        break
      if z == endZ and y == endY and x == endX:
        miss = initHitResult(B)
        break
      var tx = float32(x)
      if endX > x: tx = float32(x) + 1.0'f32
      elif endX == x: tx = 0'f32
      var ty = float32(y)
      if endY > y: ty = float32(y) + 1.0'f32
      elif endY == y: ty = 0'f32
      var tz = float32(z)
      if endZ > z: tz = float32(z) + 1.0'f32
      elif endZ == z: tz = 0'f32
      let ax = A.x
      let ay = A.y
      let az = A.z
      let dx = B.x - ax
      var fx = 999.0'f32
      if x != endX:
        fx = (tx - ax) / dx
      let dy = B.y - ay
      var fy = 999.0'f32
      if y != endY:
        fy = (ty - ay) / dy
      let dz = B.z - az
      var fz = 999.0'f32
      if z != endZ:
        fz = (tz - az) / dz
      if not (fx >= fy) and not (fx >= fz):
        x = x +% (if endX > x: 1'i32 else: -1'i32)
        A.x = tx
        A.y = ay + dy * fx
        A.z = az + dz * fx
      elif not (fy >= fz):
        y = y +% (if endY > y: 1'i32 else: -1'i32)
        A.x = ax + dx * fy
        A.y = ty
        A.z = az + dz * fy
      else:
        z = z +% (if endZ > z: 1'i32 else: -1'i32)
        A.x = ax + dx * fz
        A.y = ay + dy * fz
        A.z = tz
      block step:
        let p = BlockPos(x: x, y: y, z: z)
        let fb = self.getBlockAndData(p)
        var blk = Block.mBlocks[fb.id.value]
        var buf = initAABB()
        var isBorder = false
        if not a5:
          if self.hasBorderBlock(BlockPos(x: x, y: 0, z: z)):
            blk = Block.mBorder
            discard blk.getAABB(self, p, buf, 0, false, 0)
            buf.min.y = 0'f32
            buf.max.y = float32(int32(self.maxHeight))
            isBorder = true
        if blk == nil:
          break step
        if startMat != nil:
          if not liquid:
            if blk.getMaterial() != startMat:
              liquid = true
        if not isBorder and solidOnly:
          if blk.getAABB(self, p, buf, 0, false, 0).isEmpty():
            break step
        if not blk.mayPick(self, int32(fb.data), liquid):
          break step
        if liquid and blk.getMaterial().isLiquid():
          if isBorder:
            liquidHit = clip(blk, self, p, A, B, false, 0, buf)
          else:
            liquidHit = blk.clip(self, p, A, B, false, 0)
          hasLiquidHit = true
          liquid = false
          break step

        if isBorder:
          result = clip(blk, self, p, a, B, false, int32(fb.data), buf)
        else:
          result = blk.clip(self, p, a, B, false, int32(fb.data))
        result.isHitLiquid = hasLiquidHit
        if hasLiquidHit:
          result.liquidFace = liquidHit.face
          result.liquid = liquidHit.blockPos
          result.liquidPos = liquidHit.pos
        if (uint32(ord(result.kind)) and 0xfffffffe'u32) != 2:
          return
      dec count
      if count == 0:
        break
  miss.isHitLiquid = hasLiquidHit
  if hasLiquidHit:
    miss.liquidFace = liquidHit.face
    miss.liquid = liquidHit.blockPos
    miss.liquidPos = liquidHit.pos
  return miss

proc getBlockAndData(self: BlockSource, x: int32, y: int32, z: int32): FullBlock {.impl: "blocksource_getBlockAndDataV2".} =
  self.getBlockAndData(BlockPos(x: x, y: y, z: z))

proc getSeenPercent(self: BlockSource, center: Vec3, box: AABB): float32 {.impl: "blocksource_getSeenPercent".} =
  let one = 1.0'f32
  let dx0 = box.max.x - box.min.x
  let fx = dx0 + one + dx0
  let stepX = one / fx
  let dz0 = box.max.z - box.min.z
  let fz = dz0 + one + dz0
  if not (stepX >= 0'f32):
    return 0'f32
  let dy0 = box.max.y - box.min.y
  let stepY = one / (dy0 + one + dy0)
  if not (stepY >= 0'f32):
    return 0'f32
  let stepZ = one / fz
  if not (stepZ >= 0'f32):
    return 0'f32
  let offX = (one - float32(ffloor(fx)) * stepX) * 0.5'f32
  let offZ = (one - float32(ffloor(fz)) * stepZ) * 0.5'f32
  var hits = 0'i32
  var total = 0'i32
  var i = 0'f32
  while true:
    var j = 0'f32
    while true:
      var k = 0'f32
      while true:
        let pt = Vec3(
          x: box.min.x + offX + (box.max.x - box.min.x) * i,
          y: box.min.y + 0.1'f32 + (box.max.y - box.min.y) * j,
          z: box.min.z + offZ + (box.max.z - box.min.z) * k)
        let hr = self.clip(pt, center, false, false, 200, false)
        if (uint32(ord(hr.kind)) and 0xfffffffe'u32) == 2:
          inc hits
        inc total
        k = k + stepZ
        if k > one:
          break
      j = j + stepY
      if j > one:
        break
    i = i + stepX
    if i > one:
      break
  float32(hits) / float32(total)

proc canProvideSupport(self: BlockSource, pos: BlockPos, face: int8, kind: BlockSupportType): bool {.impl: "blocksource_canProvideSupport".} =
  Block.mBlocks[self.getBlockID(pos).value].canProvideSupport(self, pos, face, kind)

proc isInWall(self: BlockSource, pos: Vec3): bool {.impl: "blocksource_isInWall".} =
  let p = initBlockPos(pos)
  let blk = Block.mBlocks[self.getBlockID(p).value]
  if not blk.getMaterial().isSolidBlocking() or (not blk.hasProperty(BlockProperty(0x200000)) and not blk.hasProperty(BlockProperty(0x100000))):
    false
  else:
    Block.mBlocks[self.getBlockID(p).value].isSolid()

proc onChunkDiscarded(self: BlockSource, chunk: LevelChunk) {.impl: "blocksource_onChunkDiscarded".} =
  if self.lastChunk == chunk:
    self.lastChunk = nil

proc clearCachedLastChunk(self: BlockSource) {.impl: "blocksource_clearCachedLastChunk".} =
  self.lastChunk = nil

proc fireAreaChanged(self: BlockSource, min: BlockPos, max: BlockPos) {.impl: "blocksource_fireAreaChanged".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onAreaChanged(self, min, max)
    inc i

proc fireBrightnessChanged(self: BlockSource, pos: BlockPos) {.impl: "blocksource_fireBrightnessChanged".} =
  var i = 0
  while i < self.listeners.len:
    self.listeners[i].onBrightnessChanged(self, pos)
    inc i

proc fireBlockEntityChanged(self: BlockSource, blockEntity: BlockEntity) {.impl: "blocksource_fireBlockEntityChanged".} =
  let chunk = self.getChunk(initChunkPos(blockEntity.getPosition()))
  if chunk == nil:
    return
  if self.shouldFireEvents(chunk):
    chunk.onBlockEntityChanged()
    var i = 0
    while i < self.listeners.len:
      self.listeners[i].onBlockEntityChanged(self, blockEntity)
      inc i

proc fireBlockEntityRemoved(self: BlockSource, blockEntity: var BlockEntity) {.impl: "blocksource_fireBlockEntityRemoved".} =
  var i = 0
  while i < self.listeners.len:
    if blockEntity == nil:
      return
    blockEntity = self.listeners[i].onBlockEntityRemoved(self, blockEntity)
    inc i

proc fireEntityChanged(self: BlockSource, entity: Entity) {.impl: "blocksource_fireEntityChanged".} =
  let chunk = self.getChunk(initChunkPos(initBlockPos(entity.getPos())))
  if chunk == nil:
    return
  if self.shouldFireEvents(chunk):
    var i = 0
    while i < self.listeners.len:
      self.listeners[i].onEntityChanged(self, entity)
      inc i

proc isEmptyBlock(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isEmptyBlock".} =
  self.getBlockID(pos).value == 0

proc allowsRunes(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_allowsRunes".} =
  Block.mBlocks[self.getBlockID(pos).value].getAllowsRunes()

proc isEmptyBlock(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_isEmptyBlockV2".} =
  self.getBlockID(BlockPos(x: x, y: y, z: z)).value == 0

proc getTopBlock(self: BlockSource, x: int32, y: var int32, z: int32): BlockID {.impl: "blocksource_getTopBlock".} =
  var i = 0x3f'i32
  while true:
    y = i
    let id = self.getBlockID(BlockPos(x: x, y: i + 1, z: z))
    i = y + 1
    if id.value == 0:
      break
  self.getBlockID(BlockPos(x: x, y: y, z: z))

proc getChunkAt(self: BlockSource, x: int32, y: int32, z: int32): LevelChunk {.impl: "blocksource_getChunkAtV2".} =
  self.getChunk(initChunkPos(BlockPos(x: x, y: y, z: z)))

proc tryGetBiome(self: BlockSource, pos: BlockPos): Biome {.impl: "blocksource_tryGetBiome".} =
  let p = BlockPos(x: pos.x, y: 0, z: pos.z)
  let chunk = self.getChunk(initChunkPos(p))
  if chunk == nil:
    return nil
  if p.y > -1 and p.y < int32(self.maxHeight):
    return chunk.getBiome(initChunkBlockPos(p))
  nil

proc getBiome(self: BlockSource, pos: BlockPos): Biome {.impl: "blocksource_getBiome".} =
  result = self.tryGetBiome(pos)
  if result == nil:
    result = Biome.getBiome(self.dimension.getDefaultBiome())

proc setGrassColor(self: BlockSource, color: int32, pos: BlockPos, flags: int32) {.impl: "blocksource_setGrassColor".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return
  if not chunk.isReadOnly():
    chunk.setGrassColor(color, initChunkBlockPos(pos))
    if self.shouldFireEvents(chunk):
      let b = self.getBlockAndData(pos)
      self.blockChanged(pos, b, FullBlock(id: b.id, data: 0), flags, nil)

proc getGrassColor(self: BlockSource, pos: BlockPos): int32 {.impl: "blocksource_getGrassColor".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return 0
  chunk.getGrassColor(initChunkBlockPos(pos))

proc findNextTopSolidBlockUnder(self: BlockSource, pos: var BlockPos): bool {.impl: "blocksource_findNextTopSolidBlockUnder".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  let top = int32(cast[int16](uint16((chunk.subChunkCount shl 4) and 0xffff)))
  if not (pos.y < top):
    pos.y = top
  while true:
    let id = self.getBlockID(pos)
    let y = pos.y
    pos.y = y - 1
    if id.value == 0:
      while true:
        if Block.mBlocks[self.getBlockID(pos).value].getMaterial().isSolidBlocking():
          return true
        let yy = pos.y
        pos.y = yy - 1
        if not (0 < yy):
          break
      return false
    if not (0 < y):
      break
  false

proc findNextSpawnBlockUnder(self: BlockSource, pos: var BlockPos): bool {.impl: "blocksource_findNextSpawnBlockUnder".} =
  if self.hasBlock(pos):
    while true:
      let id = self.getBlockID(pos)
      pos.y = pos.y - 1
      let mat = Block.mBlocks[id.value].getMaterial()
      if mat.isType(MaterialType(0)) or mat.isType(MaterialType(5)):
        while true:
          if Block.mBlocks[self.getBlockID(pos).value].getMaterial().isSolidBlocking():
            break
          let y = pos.y
          pos.y = y - 1
          if y < 1:
            return false
        if not Block.mBlocks[self.getBlockID(pos).value].hasProperty(BlockProperty(2)):
          return true
        if not SlabBlock.isBottomSlab(int32(self.getData(pos))):
          return true
        return self.findNextSpawnBlockUnder(pos)
      if not (-1 < pos.y):
        break
  false

proc getTopRainBlockPos(self: BlockSource, pos: BlockPos): BlockPos {.impl: "blocksource_getTopRainBlockPos".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return BlockPos(x: -1, y: -1, z: -1)
  chunk.getTopRainBlockPos(initChunkBlockPos(pos))

proc checkIsTopRainBlockPos(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_checkIsTopRainBlockPos".} =
  let chunk = self.getChunk(initChunkPos(pos))
  if chunk == nil:
    return false
  let top = chunk.getTopRainBlockPos(initChunkBlockPos(pos))
  pos.x == top.x and pos.y == top.y and pos.z == top.z

proc shouldFreezeIgnoreNeighbors(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_shouldFreezeIgnoreNeighbors".} =
  self.shouldFreeze(pos, false)

proc shouldFreeze(self: BlockSource, pos: BlockPos, checkNeighbors: bool): bool {.impl: "blocksource_shouldFreeze".} =
  var biome = self.tryGetBiome(pos)
  if biome == nil:
    biome = Biome.getBiome(self.dimension.getDefaultBiome())
  let t = biome.getTemperature()
  let thr = Biome.RAIN_TEMP_THRESHOLD
  if t > thr:
    return false
  if pos.y < 0:
    return false
  if int32(self.maxHeight) <= pos.y:
    return false
  if 9 < (self.getBrightnessPair(pos).blk).value:
    return false
  let id = self.getBlockID(pos).value
  if (id != Block.mStillWater.blockId.value and id != Block.mFlowingWater.blockId.value) or self.getData(pos) != 0:
    return false
  if checkNeighbors:
    if self.isWaterAt(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)) and
        self.isWaterAt(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)) and
        self.isWaterAt(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)) and
        self.isWaterAt(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)):
      return false
  true

proc isWaterAt(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isWaterAt".} =
  Block.mBlocks[self.getBlockID(pos).value].getMaterial().isType(MaterialType(5))

proc shouldThaw(self: BlockSource, pos: BlockPos, a1: bool): bool {.impl: "blocksource_shouldThaw".} =
  var biome = self.tryGetBiome(pos)
  if biome == nil:
    biome = Biome.getBiome(self.dimension.getDefaultBiome())
  let t = biome.getTemperature()
  let thr = Biome.RAIN_TEMP_THRESHOLD
  if not (t > thr):
    return false
  if pos.y < 0:
    return false
  if int32(self.maxHeight) <= pos.y:
    return false
  if self.getBlockID(pos).value == Block.mIce.blockId.value:
    if a1:
      if self.isIceAt(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)) and
          self.isIceAt(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)) and
          self.isIceAt(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)) and
          self.isIceAt(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)):
        return false
    return true
  false

proc isIceAt(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isIceAt".} =
  if Block.mBlocks[self.getBlockID(pos).value].getMaterial().isType(MaterialType(0x12)):
    true
  else:
    Block.mBlocks[self.getBlockID(pos).value].getMaterial().isType(MaterialType(1))

proc isSnowTemperature(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isSnowTemperature".} =
  var biome = self.tryGetBiome(pos)
  if biome == nil:
    biome = Biome.getBiome(self.dimension.getDefaultBiome())
  let t = biome.getTemperature()
  let thr = Biome.RAIN_TEMP_THRESHOLD
  not (t > thr)

proc canSeeSkyFromBelowWater(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_canSeeSkyFromBelowWater".} =
  let sea = int32(self.dimension.seaLevel)
  if pos.y < sea:
    var p = initBlockPos(Vec3(x: float32(pos.x), y: float32(sea), z: float32(pos.z)))
    if not self.canSeeSky(p):
      dec p.y
      let blk = Block.mBlocks[self.getBlockID(p).value]
      if pos.y < p.y:
        while true:

          let b = self.getRawBrightness(pos, true).value
          if not (0'f32 >= self.dimension.getBrightnessRamp()[][b]):
            if not blk.getMaterial().isLiquid():
              return false
          dec p.y
          if not (pos.y < p.y):
            break
      true
    else:
      false
  else:
    self.canSeeSky(pos)

proc isHumidAt(self: BlockSource, pos: BlockPos): bool {.impl: "blocksource_isHumidAt".} =
  var biome = self.tryGetBiome(pos)
  if biome == nil:
    biome = Biome.getBiome(self.dimension.getDefaultBiome())
  biome.isHumid()

proc getRawBrightness(self: BlockSource, x: int32, y: int32, z: int32, propagate: bool): Brightness {.impl: "blocksource_getRawBrightnessV2".} =
  self.getRawBrightness(BlockPos(x: x, y: y, z: z), propagate)

proc getAboveTopSolidBlock(self: BlockSource, x: int32, z: int32, a2: bool, a3: bool): int32 {.impl: "blocksource_getAboveTopSolidBlockV2".} =
  int32(self.getAboveTopSolidBlock(BlockPos(x: x, y: int32(self.maxHeight) - 1, z: z), a2, a3))

proc canSeeSky(self: BlockSource, x: int32, y: int32, z: int32): bool {.impl: "blocksource_canSeeSkyV2".} =
  self.canSeeSky(BlockPos(x: x, y: y, z: z))

proc getHeightmap(self: BlockSource, x: int32, z: int32): int32 {.impl: "blocksource_getHeightmapV2".} =
  int32(self.getHeightmap(BlockPos(x: x, y: 0, z: z)))

proc getBlockEntity(self: BlockSource, x: int32, y: int32, z: int32): BlockEntity {.impl: "blocksource_getBlockEntityV2".} =
  self.getBlockEntity(BlockPos(x: x, y: y, z: z))

proc isOwnerThread(self: BlockSource): bool {.impl: "blocksource_isOwnerThread".} =
  threadSelf() == self.ownerThread

proc isPositionUnderLiquid(self: BlockSource, pos: BlockPos, material: MaterialType): bool {.impl: "blocksource_isPositionUnderLiquid".} =
  let mat = Block.mBlocks[self.getBlockID(pos).value].getMaterial()
  if not mat.isLiquid():
    false
  elif not mat.isType(material):
    false
  else:
    let h = LiquidBlock.getHeightFromData(int32(self.getData(pos)))
    not (float32(pos.y) >= (cast[float32](0x3de38e39'u32) - h) + float32(pos.y + 1))

proc getPublicSource(self: BlockSource): bool {.impl: "blocksource_getPublicSource".} =
  self.publicSource

proc isNearUnloadedChunks(self: BlockSource, pos: ChunkPos): bool {.impl: "blocksource_isNearUnloadedChunks".} =
  not self.hasChunksAt(self.generateUnloadedChunkAABB(pos))

proc generateUnloadedChunkAABB(self: BlockSource, pos: ChunkPos): AABB {.impl: "blocksource_generateUnloadedChunkAABB".} =
  let b = initBlockPos(pos, 0)
  result = initAABB(initVec3(BlockPos(x: b.x - 0x10, y: b.y - 0x10, z: b.z - 0x10)), initVec3(BlockPos(x: b.x + 0x20, y: b.y + 0x20, z: b.z + 0x20)))
  result.max.y = float32(int32(self.maxHeight))
  result.min.y = 0'f32
