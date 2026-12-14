import api, structurestypes
proc construct(self: var StructureSettings) {.impl: "structuresettings_construct".} =
  self.integrity = 1.0'f32
  self.mirror = Mirror(0)
  self.seed = 0
  self.ignoreEntities = false
  self.rotation = Rotation(0)
  self.ignoreStructureBlocks = true
  self.ignoreBlock = nil
  self.chunkPos.x = ChunkPos.INVALID.x
  self.chunkPos.z = ChunkPos.INVALID.z
  self.boundingBox.x0 = 2147483647
  self.boundingBox.y0 = 2147483647
  self.boundingBox.z0 = 2147483647
  self.boundingBox.x1 = -2147483647
  self.boundingBox.y1 = -2147483647
  self.boundingBox.z1 = -2147483647

proc construct(self: var StructureSettings, mirror: Mirror, rotation: Rotation, ignoreEntities: bool, ignoreBlock: Block, box: BoundingBox) {.impl: "structuresettings_constructV2".} =
  self.integrity = 1.0'f32
  self.seed = 0
  self.mirror = mirror
  self.rotation = rotation
  self.ignoreEntities = ignoreEntities
  self.ignoreStructureBlocks = true
  self.ignoreBlock = ignoreBlock
  self.chunkPos.x = ChunkPos.INVALID.x
  self.chunkPos.z = ChunkPos.INVALID.z
  self.boundingBox = box

proc retrieveRandom(self: StructureSettings, random: var Random) {.impl: "structuresettings_retrieveRandom".} =
  if self.seed == 0:
    var fresh: Random
    construct(fresh)
    random = fresh
  let seed = self.seed
  random.seed = seed
  random.mti = 0x271
  random.haveNextNextGaussian = false
  random.nextNextGaussian = 0.0'f32
  random.mt[0] = seed
  var prev = seed
  for i in 1 .. 397:
    prev = (prev shr 30 xor prev) * 0x6c078965'u32 + uint32(i)
    random.mt[i] = prev
  random.mti = 0x270
  random.initedIdx = 0x18e

proc setMirror(self: var StructureSettings, mirror: Mirror) {.impl: "structuresettings_setMirror".} =
  self.mirror = mirror

proc setRotation(self: var StructureSettings, rotation: Rotation) {.impl: "structuresettings_setRotation".} =
  self.rotation = rotation

proc setIgnoreEntities(self: var StructureSettings, ignore: bool) {.impl: "structuresettings_setIgnoreEntities".} =
  self.ignoreEntities = ignore

proc setIgnoreBlock(self: var StructureSettings, blockType: Block) {.impl: "structuresettings_setIgnoreBlock".} =
  self.ignoreBlock = blockType

proc setSeed(self: var StructureSettings, seed: uint32) {.impl: "structuresettings_setSeed".} =
  self.seed = seed

proc setIntegrity(self: var StructureSettings, integrity: float32) {.impl: "structuresettings_setIntegrity".} =
  self.integrity = if 1.0'f32 < integrity: 1.0'f32 else: maxss(0.0'f32, integrity)

proc getIgnoreBlock(self: StructureSettings): Block {.impl: "structuresettings_getIgnoreBlock".} =
  self.ignoreBlock

proc setChunkPos(self: var StructureSettings, chunkPos: ChunkPos) {.impl: "structuresettings_setChunkPos".} =
  self.chunkPos = chunkPos

proc setBoundingBox(self: var StructureSettings, box: BoundingBox) {.impl: "structuresettings_setBoundingBox".} =
  self.boundingBox = box

proc getMirror(self: StructureSettings): Mirror {.impl: "structuresettings_getMirror".} =
  self.mirror

proc ignoreStructureBlocks(self: var StructureSettings, ignore: bool) {.impl: "structuresettings_ignoreStructureBlocks".} =
  self.ignoreStructureBlocks = ignore

proc getRotation(self: StructureSettings): Rotation {.impl: "structuresettings_getRotation".} =
  self.rotation

proc getChunkPos(self: StructureSettings): ChunkPos {.impl: "structuresettings_getChunkPos".} =
  self.chunkPos

proc isIgnoreEntities(self: StructureSettings): bool {.impl: "structuresettings_isIgnoreEntities".} =
  self.ignoreEntities

proc isIgnoreBlock(self: StructureSettings): Block {.impl: "structuresettings_isIgnoreBlock".} =
  self.ignoreBlock

proc getBoundingBox(self: var StructureSettings): BoundingBox {.impl: "structuresettings_getBoundingBox".} =
  if self.boundingBox.x1 >= self.boundingBox.x0:
    if self.boundingBox.y1 >= self.boundingBox.y0:
      if self.boundingBox.z1 >= self.boundingBox.z0:
        return self.boundingBox
  if self.chunkPos.x == ChunkPos.INVALID.x:
    if self.chunkPos.z == ChunkPos.INVALID.z:
      return self.boundingBox
    if self.chunkPos.x == ChunkPos.INVALID.x:
      self.boundingBox.x0 = (if self.chunkPos.z != ChunkPos.INVALID.z: (self.chunkPos.x *% 16) else: 2147483647)
      self.boundingBox.y0 = (if self.chunkPos.z != ChunkPos.INVALID.z: 0'i32 else: 2147483647)
      self.boundingBox.z0 = (if self.chunkPos.z != ChunkPos.INVALID.z: (self.chunkPos.z *% 16) else: 2147483647)
      self.boundingBox.x1 = (if self.chunkPos.z != ChunkPos.INVALID.z: ((self.chunkPos.x *% 16) +% 15) else: -2147483647)
      self.boundingBox.y1 = (if self.chunkPos.z != ChunkPos.INVALID.z: 127'i32 else: -2147483647)
      self.boundingBox.z1 = (if self.chunkPos.z != ChunkPos.INVALID.z: ((self.chunkPos.z *% 16) +% 15) else: -2147483647)
      return self.boundingBox
  self.boundingBox.x0 = (self.chunkPos.x *% 16)
  self.boundingBox.y0 = 0
  self.boundingBox.z0 = (self.chunkPos.z *% 16)
  self.boundingBox.x1 = ((self.chunkPos.x *% 16) +% 15)
  self.boundingBox.y1 = 127
  self.boundingBox.z1 = ((self.chunkPos.z *% 16) +% 15)
  return self.boundingBox

proc updateBoundingBoxFromChunkPos(self: var StructureSettings) {.impl: "structuresettings_updateBoundingBoxFromChunkPos".} =
  if self.chunkPos.x == ChunkPos.INVALID.x:
    self.boundingBox.x0 = (if self.chunkPos.z != ChunkPos.INVALID.z: (self.chunkPos.x *% 16) else: 2147483647)
    self.boundingBox.y0 = (if self.chunkPos.z != ChunkPos.INVALID.z: 0'i32 else: 2147483647)
    self.boundingBox.z0 = (if self.chunkPos.z != ChunkPos.INVALID.z: (self.chunkPos.z *% 16) else: 2147483647)
    self.boundingBox.x1 = (if self.chunkPos.z != ChunkPos.INVALID.z: ((self.chunkPos.x *% 16) +% 15) else: -2147483647)
    self.boundingBox.y1 = (if self.chunkPos.z != ChunkPos.INVALID.z: 127'i32 else: -2147483647)
    self.boundingBox.z1 = (if self.chunkPos.z != ChunkPos.INVALID.z: ((self.chunkPos.z *% 16) +% 15) else: -2147483647)
    return
  self.boundingBox.x0 = (self.chunkPos.x *% 16)
  self.boundingBox.y0 = 0
  self.boundingBox.z0 = (self.chunkPos.z *% 16)
  self.boundingBox.x1 = ((self.chunkPos.x *% 16) +% 15)
  self.boundingBox.y1 = 127
  self.boundingBox.z1 = ((self.chunkPos.z *% 16) +% 15)

proc getBoundingBoxConst(self: StructureSettings): BoundingBox {.impl: "structuresettings_getBoundingBoxConst".} =
  self.boundingBox

proc isIgnoreStructureBlocks(self: StructureSettings): bool {.impl: "structuresettings_isIgnoreStructureBlocks".} =
  self.ignoreStructureBlocks

proc calculateBoundingBox(self: StructureSettings, chunkPos: ChunkPos): BoundingBox {.impl: "structuresettings_calculateBoundingBox".} =
  if chunkPos.x == ChunkPos.INVALID.x:
    if chunkPos.z == ChunkPos.INVALID.z:
      result.x0 = 2147483647
      result.y0 = 2147483647
      result.z0 = 2147483647
      result.x1 = -2147483647
      result.y1 = -2147483647
      result.z1 = -2147483647
      return
  result.y0 = 0
  result.x1 = 0
  result.z0 = 0
  result.x0 = (chunkPos.x *% 16)
  result.y0 = 0
  result.z0 = (chunkPos.z *% 16)
  result.x1 = ((chunkPos.x *% 16) +% 15)
  result.y1 = 127
  result.z1 = ((chunkPos.z *% 16) +% 15)

proc getSeed(self: StructureSettings): uint32 {.impl: "structuresettings_getSeed".} =
  self.seed

proc getIntegrity(self: StructureSettings): float32 {.impl: "structuresettings_getIntegrity".} =
  self.integrity
