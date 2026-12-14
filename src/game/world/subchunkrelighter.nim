import api

template bv(b: untyped): uint8 = uint8(b.value)

template scX(self: SubChunkRelighter, c: uint32): uint32 = (c shr (self.coordMasks[11] and 0x1f)) and self.coordMasks[7]
template scY(self: SubChunkRelighter, c: uint32): uint32 = (c shr (self.coordMasks[9] and 0x1f)) and self.coordMasks[7]
template scZ(self: SubChunkRelighter, c: uint32): uint32 = (c shr (self.coordMasks[10] and 0x1f)) and self.coordMasks[7]

template blockIndex(self: SubChunkRelighter, c: uint32): uint32 =
  ((self.coordMasks[4] and c) shr (self.coordMasks[5] and 0x1f)) or (self.coordMasks[0] and c) or
    ((self.coordMasks[1] and c) shr (self.coordMasks[2] and 0x1f))

template touchedIndex(self: SubChunkRelighter, c: uint32): uint32 =
  self.scY(c) + self.scZ(c) * 4 + self.scX(c) * 16

proc lightAt(self: SubChunkRelighter, c: uint32): uint8 =
  let sub = self.subChunks[self.scX(c)][self.scZ(c)][self.scY(c)]
  if sub.isNil: self.defaultLight else: sub.light[self.blockIndex(c)]

proc idAt(self: SubChunkRelighter, c: uint32): uint8 =
  let sub = self.subChunks[self.scX(c)][self.scZ(c)][self.scY(c)]
  if sub.isNil: self.airId else: sub.blocks[self.blockIndex(c)]

proc outOfBounds(self: SubChunkRelighter, c: uint32): bool =
  let m = self.coordMasks[8]
  let z = ((c shr (self.coordMasks[3] and 0x1f)) and m) + self.scZ(c) * 16
  if z > 0x2e: return true
  let y = (m and c) + self.scY(c) * 16
  if y > 0x2e: return true
  let x = ((c shr (self.coordMasks[6] and 0x1f)) and m) + self.scX(c) * 16
  if x > 0x2e: return true
  x == 0 or y == 0 or z == 0

proc setAndPropagateLight(self: var SubChunkRelighter, pos: Pos, light: uint8) {.impl: "subchunkrelighter_setAndPropagateLight".} =
  let x = pos.x
  let y = pos.y
  let z = pos.z
  var c = (uint32(x and 0xf) shl (self.coordMasks[6] and 0x1f)) or uint32(y and 0xf) or
    (cast[uint32](y div 16) shl (self.coordMasks[9] and 0x1f)) or
    (cast[uint32](z div 16) shl (self.coordMasks[10] and 0x1f)) or
    (uint32(z and 0xf) shl (self.coordMasks[3] and 0x1f)) or
    (cast[uint32](x div 16) shl (self.coordMasks[11] and 0x1f))
  let idx = self.blockIndex(c)
  let sx = self.scX(c)
  let sy = self.scY(c)
  let sz = self.scZ(c)
  var sub = self.subChunks[sx][sz][sy]
  if sub.isNil:
    self.createSubChunk(sx, sy, sz)
    sub = self.subChunks[sx][sz][sy]
  self.subChunkTouched[sy + sz * 4 + sx * 16] = true
  let cur = sub.light[idx]
  var blk = cur
  if (cur and 0xf) < (light and 0xf):
    blk = light and 0xf
  var sky = cur shr 4
  if sky < (light shr 4):
    sky = light shr 4
  sub.light[idx] = (blk and 0xf) or (sky shl 4)
  if (light and 0xf) != 0:
    c = c or self.coordMasks[12]
  if light > 0xf:
    c = c or self.coordMasks[13]
  self.propagateLight(c)

proc construct(self: var SubChunkRelighter, source: BlockSource, subChunkIndex: uint32, chunkPos: ChunkPos, a3: bool, a4: bool) {.impl: "subchunkrelighter_construct".} =
  if not SubChunkRelighter.mStaticsReady:
    construct(SubChunkRelighter.mDarkSubChunk, false, false)
    construct(SubChunkRelighter.mLitSubChunk, true, false)
    SubChunkRelighter.mStaticsReady = true
  self.chunkPos = chunkPos
  self.subChunkIndex = subChunkIndex
  self.source = source
  self.queue = @[]
  self.checkBounds = false
  self.coordMasks = [0xf'u32, 0x3c0, 2, 6, 0xf000, 4, 0xc, 3, 0xf, 4, 0xa, 0x10,
    0x20000000, 0x40000000, 0x1000, 1, 0x40]
  let fallback = if a4: addr SubChunkRelighter.mLitSubChunk else: addr SubChunkRelighter.mDarkSubChunk
  for x in 0 ..< 3:
    for z in 0 ..< 4:
      for y in 0 ..< 4:
        self.subChunks[x][z][y] = nil
  for i in 0 ..< 48:
    self.subChunkPresent[i] = false
    self.subChunkTouched[i] = false
  for x in 0 ..< 3:
    for z in 0 ..< 3:
      let chunk = source.getChunk(ChunkPos(x: chunkPos.x + int32(x) - 1, z: chunkPos.z + int32(z) - 1))
      for k in 0 ..< 3:
        let i = subChunkIndex + uint32(k) - 1
        if chunk.isNil or chunk.isReadOnly() or i > 0xf:
          self.subChunks[x][z][k] = fallback
        else:
          self.subChunks[x][z][k] = if i < chunk.subChunkCount: chunk.subChunks[i] else: nil
          self.subChunkPresent[x * 16 + z * 4 + k] = true
  self.checkBounds = a3
  let dim = source.getDimension2()
  self.defaultLight = (bv(dim.defaultBrightness.blk) and 0xf) or (bv(dim.defaultBrightness.sky) shl 4)
  self.airId = bv(Block.mAir.blockId)
proc destruct(self: var SubChunkRelighter) {.impl: "subchunkrelighter_destruct".} =
  discard

proc runPropagation(self: var SubChunkRelighter) {.impl: "subchunkrelighter_runPropagation".} =
  var i = 0
  while i < self.queue.len:
    let c = self.queue[i]
    inc i
    self.propagateLight(c)
  self.queue.setLen(0)

proc propagateLight(self: var SubChunkRelighter, coord: uint32) {.impl: "subchunkrelighter_propagateLight".} =
  let pair = self.lightAt(coord)
  if self.checkBounds and self.outOfBounds(coord):
    return
  let sky = int32(pair shr 4)
  let blk = int32(pair and 0xf)
  self.checkAndAddToQueue(coord - self.coordMasks[15], sky, blk)
  self.checkAndAddToQueue(self.coordMasks[15] + coord, sky, blk)
  self.checkAndAddToQueue(coord - self.coordMasks[14], sky, blk)
  self.checkAndAddToQueue(self.coordMasks[14] + coord, sky, blk)
  self.checkAndAddToQueue(coord - self.coordMasks[16], sky, blk)
  self.checkAndAddToQueue(coord + self.coordMasks[16], sky, blk)

proc checkAndAddToQueue(self: var SubChunkRelighter, coord: uint32, a1: int32, a2: int32) {.impl: "subchunkrelighter_checkAndAddToQueue".} =
  var c = coord
  let sub = self.subChunks[self.scX(c)][self.scZ(c)][self.scY(c)]
  let idx = self.blockIndex(c)
  let pair = if sub == nil: self.defaultLight else: sub.light[idx]
  # each step attenuates light by at least one
  if ((c and self.coordMasks[13]) == 0 or a1 <= int32(pair shr 4) + 1) and
      ((c and self.coordMasks[12]) == 0 or a2 <= int32(pair and 0xf) + 1):
    return
  let id = if sub == nil: self.airId else: sub.blocks[idx]
  var lb = int32(bv(Block.mLightBlock[id]))
  if lb == 0:
    lb = 1
  var sky = a1 - lb
  if sky < 0:
    sky = 0
  var blk = a2 - lb
  if blk < 0:
    blk = 0
  let blkFlag = self.coordMasks[12] and c
  var newSky = int32(pair shr 4)
  var skyChanged = false
  if (self.coordMasks[13] and c) != 0:
    if sky <= newSky:
      c = c and not self.coordMasks[13]
    else:
      newSky = sky
      skyChanged = true
  var newBlk = int32(pair and 0xf)
  var blkChanged = false
  if blkFlag != 0:
    if newBlk < blk:
      newBlk = blk
      blkChanged = true
    else:
      c = c and not self.coordMasks[12]
  if not blkChanged and not skyChanged:
    return
  self.setLightPair(c, newSky, newBlk)
  self.queue.add c

proc setLightPair(self: var SubChunkRelighter, coord: uint32, a1: int32, a2: int32) {.impl: "subchunkrelighter_setLightPair".} =
  let idx = self.blockIndex(coord)
  let sx = self.scX(coord)
  let sy = self.scY(coord)
  let sz = self.scZ(coord)
  var sub = self.subChunks[sx][sz][sy]
  if sub.isNil:
    self.createSubChunk(sx, sy, sz)
    sub = self.subChunks[sx][sz][sy]
  self.subChunkTouched[sy + sz * 4 + sx * 16] = true
  var b = sub.light[idx]
  var sky = b shr 4
  if int32(b and 0xf) < a2:
    b = cast[uint8](a2 and 0xff)
  if int32(sky) < a1:
    sky = cast[uint8](a1 and 0xff)
  sub.light[idx] = (b and 0xf) or (sky shl 4)

proc createSubChunk(self: var SubChunkRelighter, x: uint32, y: uint32, z: uint32) {.impl: "subchunkrelighter_createSubChunk".} =
  let chunk = self.source.getChunk(ChunkPos(x: cast[int32](x - 1) +% self.chunkPos.x, z: cast[int32](z - 1) +% self.chunkPos.z))
  chunk.createSubchunkIfValid((y - 1) + self.subChunkIndex, true)
  let count = chunk.subChunkCount
  let i = self.subChunkIndex
  if i - 1 < count:
    self.subChunks[x][z][0] = chunk.subChunks[i - 1]
  if i < count:
    self.subChunks[x][z][1] = chunk.subChunks[i]
  if i + 1 < count:
    self.subChunks[x][z][2] = chunk.subChunks[i + 1]

proc enforceLightingInvariantAndPropagate(self: var SubChunkRelighter, coord: uint32) {.impl: "subchunkrelighter_enforceLightingInvariantAndPropagate".} =
  if self.checkBounds and self.outOfBounds(coord):
    return
  if not self.subChunkPresent[self.touchedIndex(coord)]:
    return
  let id = self.idAt(coord)
  let emission = int32(bv(Block.mLightEmission[id]))
  let cur = self.lightAt(coord)
  var lb = int32(bv(Block.mLightBlock[id]))
  if lb == 0:
    lb = 1
  let curSky = int32(cur shr 4)
  var skyFloor = int32(bv(Brightness.MAX))
  if curSky != skyFloor:
    skyFloor = 0
  let neighbors = [coord - self.coordMasks[15], self.coordMasks[15] + coord,
    coord - self.coordMasks[14], self.coordMasks[14] + coord,
    coord - self.coordMasks[16], self.coordMasks[16] + coord]
  var maxSky = 0'i32
  var maxBlk = 0'i32
  for n in neighbors:
    self.subChunkTouched[self.touchedIndex(n)] = true
    let l = self.lightAt(n)
    if maxSky < int32(l shr 4):
      maxSky = int32(l shr 4)
    if maxBlk < int32(l and 0xf):
      maxBlk = int32(l and 0xf)
  var sky = maxSky - lb
  if sky < skyFloor:
    sky = skyFloor
  if sky < 0:
    sky = 0
  var blk = maxBlk - lb
  if blk < emission:
    blk = emission
  if blk < 0:
    blk = 0
  if curSky != sky or int32(cur and 0xf) != blk:
    self.setLightPair(coord, (cast[uint8](blk and 0xff) and 0xf) or (cast[uint8](sky and 0xff) shl 4))
    for n in neighbors:
      self.queue.add n

proc setLightPair(self: var SubChunkRelighter, coord: uint32, light: uint8) {.impl: "subchunkrelighter_setLightPairV2".} =
  let sx = self.scX(coord)
  let sy = self.scY(coord)
  let sz = self.scZ(coord)
  var sub = self.subChunks[sx][sz][sy]
  if sub.isNil:
    self.createSubChunk(sx, sy, sz)
    sub = self.subChunks[sx][sz][sy]
  sub.light[self.blockIndex(coord)] = light
  self.subChunkTouched[sy + sz * 4 + sx * 16] = true

proc runInvariantPropagation(self: var SubChunkRelighter) {.impl: "subchunkrelighter_runInvariantPropagation".} =
  var i = 0
  while i < self.queue.len:
    let c = self.queue[i]
    inc i
    self.enforceLightingInvariantAndPropagate(c)
  self.queue.setLen(0)

proc getTouchedSubChunks(self: var SubChunkRelighter, output: var seq[Pos]) {.impl: "subchunkrelighter_getTouchedSubChunks".} =
  output.setLen(0)
  for x in 0 ..< 3:
    for z in 0 ..< 3:
      for y in 0 ..< 3:
        if self.subChunkTouched[x * 16 + z * 4 + y]:
          output.add Pos(x: int32(x), y: int32(y), z: int32(z))
