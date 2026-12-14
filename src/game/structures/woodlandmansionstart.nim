import api, structurestypes
from game/worldgen/worldgentypes import initBlockVolume
proc construct(self: WoodlandMansionStart) {.impl: "woodlandmansionstart_construct".} =
  self.boundingBox = BoundingBox()
  self.chunkX = 0
  self.chunkZ = 0
  self.pieces = @[]
  self.position = BlockPos()

proc construct(self: WoodlandMansionStart, dimension: Dimension, source: RandomLevelSource, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "woodlandmansionstart_constructV2".} =
  self.boundingBox = BoundingBox()
  self.chunkX = chunkX
  self.chunkZ = chunkZ
  self.pieces = @[]
  self.position = BlockPos()
  self.create(dimension, source, random, chunkX, chunkZ)

proc create(self: WoodlandMansionStart, dimension: Dimension, source: RandomLevelSource, random: var Random, chunkX: int32, chunkZ: int32) {.impl: "woodlandmansionstart_create".} =
  let chunk = newLevelChunk(dimension, ChunkPos(x: chunkX, z: chunkZ), false)
  var buffer = newSeq[uint8](0x8000)
  var vol = initBlockVolume(addr buffer[0], 0x8000, nil, 0, 16, 128, 16)
  source.prepareHeights(vol, chunkX, chunkZ)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), cast[int16](vol.height))
  let drawn = random.genrand_int32() and 3
  self.rotation = Rotation(drawn)
  let turn = drawn - 1
  var farZ = 0xc'u8
  var farX = 0xc'u8
  if (turn and 0xffff) < 3:
    let shift = (turn shl 3) and 0x1f
    farZ = uint8((0x2020c'u32 shr shift) and 0xff)
    farX = uint8((0xc0202'u32 shr shift) and 0xff)
  let y = cast[int16](dimension.height) -% 1
  template top(cx, cz: uint8): int32 =
    int32(cast[int16](uint16(chunk.getAboveTopSolidBlock(ChunkBlockPos(x: cx, z: cz, y: y), dimension.showSky(), false, false) and 0xffff)))
  let h0 = top(7, 7)
  let h1 = top(7, farZ)
  let h2 = top(farX, 7)
  let h3 = top(farX, farZ)
  let a = if h0 <= h1: h0 else: h1
  let b = if h2 <= h3: h2 else: h3
  let lowest = if a <= b: a else: b
  if lowest < 0x3c:
    self.valid = false
  else:
    self.position = BlockPos(x: (chunkX shl 4) or 8, y: lowest +% 1, z: (chunkZ shl 4) or 8)
    WoodlandMansionPieces.generateMansion(dimension.getLevel().getStructureManager()[], self.position, self.rotation, self.pieces, random)
    self.calculateBoundingBox()
    self.valid = true
    dimension.getLevel().getEventing().fireEventStructureGenerated(StructureFeatureType(8), self.position.x, self.position.y, self.position.z, self.pieces)

proc postProcess(self: WoodlandMansionStart, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "woodlandmansionstart_postProcess".} =
  result = StructureStart_postProcess(self, region, random, box)
  if box.x0 <= box.x1:
    let y = self.boundingBox.y0
    var x = box.x0
    while true:
      var z = box.z0
      if z <= box.z1:
        while true:
          if not region.isEmptyBlock(BlockPos(x: x, y: y, z: z)) and self.boundingBox.isInside(x, y, z):
            for piece in self.pieces:
              if piece.boundingBox.isInside(x, y, z):
                self.fillCobblestone(BlockPos(x: x, y: y, z: z), region, box)
                break
          let last = z
          z = z +% 1
          if not (last < box.z1):
            break
      let last = x
      x = x +% 1
      if not (last < box.x1):
        break
  let east = RotationUtil.rotate(self.rotation, 5)
  let north = RotationUtil.rotate(self.rotation, 2)
  let south = RotationUtil.rotate(self.rotation, 3)
  let down = RotationUtil.rotate(self.rotation, 0)
  var p = self.position.relative(east, 9).relative(down, 1).relative(south, 2)
  var state = Block.mStoneStairs.getBlockState(BlockStateBlockStates(0xc))
  var data = lo8(cast[uint32](self.convertToStairsDirection(south)) shl ((state.endBit + 1'u32 - state.numBits) and 0x1f))
  self.makeStairs(p, data, north, down, region, box)
  p = p.relative(east, 1)
  self.makeStairs(p, data, north, down, region, box)
  p = self.position.relative(east, 9).relative(down, 1).relative(south, 0xc)
  state = Block.mStoneStairs.getBlockState(BlockStateBlockStates(0xc))
  data = lo8(cast[uint32](self.convertToStairsDirection(north)) shl ((state.endBit + 1'u32 - state.numBits) and 0x1f))
  self.makeStairs(p, data, south, down, region, box)
  p = p.relative(east, 1)
  self.makeStairs(p, data, south, down, region, box)

proc fillCobblestone(self: WoodlandMansionStart, pos: BlockPos, region: BlockSource, box: BoundingBox) {.impl: "woodlandmansionstart_fillCobblestone".} =
  if (pos.y - 1) >= 2:
    var i: int32 = (pos.y - 1)
    while true:
      if not region.isEmptyBlock(BlockPos(x: pos.x, y: i, z: pos.z)):
        if not region.getBlock(BlockPos(x: pos.x, y: i, z: pos.z)).getMaterial().isLiquid():
          break
      if pos.x < box.x0:
        break
      else:
        if pos.x > box.x1:
          break
        else:
          if pos.z < box.z0:
            break
          else:
            if pos.z > box.z1:
              break
            else:
              if i < box.y0:
                break
              else:
                if i > box.y1:
                  break
                else:
                  discard region.setBlock(BlockPos(x: pos.x, y: i, z: pos.z), bid(mCobblestone), 2)
                  if (i - 1) > 1:
                    dec i
                    continue
                  else:
                    break

proc convertToStairsDirection(self: WoodlandMansionStart, direction: int8): int32 {.impl: "woodlandmansionstart_convertToStairsDirection".} =
  if uint8(direction - 2) < 4: 5 - int32(direction) else: 0

proc makeStairs(self: WoodlandMansionStart, pos: BlockPos, data: uint8, direction: int8, side: int8, region: BlockSource, box: BoundingBox) {.impl: "woodlandmansionstart_makeStairs".} =
  if region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z)):
    var i: int32 = pos.x
    var j: int32 = pos.y
    var k: int32 = pos.z
    while true:
      if i < box.x0:
        break
      else:
        if i > box.x1:
          break
        else:
          if k < box.z0:
            break
          else:
            if k > box.z1:
              break
            else:
              if j < box.y0:
                break
              else:
                if j > box.y1:
                  break
                else:
                  discard region.setBlockAndData(BlockPos(x: i, y: j, z: k), makeFullBlock(bid(mStoneStairs), data), 2, nil)
                  self.fillCobblestone(BlockPos(x: i, y: j, z: k), region, box)
                  let r1 = BlockPos(x: i, y: j, z: k).relative(cast[int8](lo8(int32(side))), 1)
                  let r2 = r1.relative(cast[int8](lo8(int32(direction))), 1)
                  if region.isEmptyBlock(r2):
                    i = r2.x
                    j = r2.y
                    k = r2.z
                    continue
                  else:
                    break

proc isValid(self: WoodlandMansionStart): bool {.impl: "woodlandmansionstart_isValid".} =
  self.valid

proc getType(self: WoodlandMansionStart): StructureFeatureType {.impl: "woodlandmansionstart_getType".} =
  StructureFeatureType(8)

proc createFromSlashCommand(self: WoodlandMansionStart, dimension: Dimension, source: ChunkSource, random: var Random, pos: BlockPos): BoundingBox {.impl: "woodlandmansionstart_createFromSlashCommand".} =
  self.position = pos

  let chunk = newLevelChunk(dimension, ChunkPos(x: pos.x, z: pos.z), false)
  var buffer = newSeq[uint8](0x8000)
  var vol = initBlockVolume(addr buffer[0], 0x8000, nil, 0, 16, 128, 16)
  source.prepareHeights(vol, pos.x, pos.z)
  chunk.setAllBlockIDs(Buffer_span_BlockID(data: vol.blocks, dataEnd: vol.blocksEnd), cast[int16](vol.height))
  self.rotation = Rotation(random.genrand_int32() and 3)
  WoodlandMansionPieces.generateMansion(dimension.getLevel().getStructureManager()[], self.position, self.rotation, self.pieces, random)
  self.calculateBoundingBox()
  self.valid = true
  dimension.getLevel().getEventing().fireEventStructureGenerated(StructureFeatureType(8), self.position.x, self.position.y, self.position.z, self.pieces)
  BoundingBox(x0: self.boundingBox.x0 -% 5, y0: 0, z0: self.boundingBox.z0 -% 5,
    x1: self.boundingBox.x1 +% 5, y1: self.boundingBox.y1, z1: self.boundingBox.z1 +% 5)

proc addAdditionalSaveData(self: WoodlandMansionStart, tag: CompoundTag) {.impl: "woodlandmansionstart_addAdditionalSaveData".} =
  StructureStart_addAdditionalSaveData(self, tag)
  tag.putBoolean("IsValid", self.valid)

proc readAdditionalSaveData(self: WoodlandMansionStart, tag: CompoundTag) {.impl: "woodlandmansionstart_readAdditionalSaveData".} =
  StructureStart_readAdditionalSaveData(self, tag)
  if not tag.contains("IsValid"):
    self.valid = true
  else:
    self.valid = tag.getBoolean("IsValid")

proc destruct(self: WoodlandMansionStart) {.impl: "woodlandmansionstart_destruct".} =
  discard
