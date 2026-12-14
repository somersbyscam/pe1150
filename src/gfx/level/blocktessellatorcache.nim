import api
import gfx/level/gfxleveltypes

proc fill(self: var BlockTessellatorCache, region: BlockSource, pos: BlockPos, light: uint8, blk: Block) =
  self.region = region
  self.origin = BlockPos(x: pos.x -% 2, y: pos.y -% 2, z: pos.z -% 2)
  let pair = BrightnessPair(sky: Brightness(value: light), blk: Brightness(value: light))
  for i in 0 ..< 8000:
    self.lightColors[i] = pair
  for i in 0 ..< 8000:
    self.blocks[i] = unowned(blk)
  for i in 0 ..< 8000:
    self.data[i] = 0xff

proc cellIndex(self: BlockTessellatorCache, pos: BlockPos): int32 =
  (pos.x -% self.origin.x) *% 400 +% pos.z +% (pos.y -% self.origin.y) *% 20 -% self.origin.z

proc reset(self: var BlockTessellatorCache, region: BlockSource, pos: BlockPos) {.impl: "blocktessellatorcache_reset".} =
  self.fill(region, pos, Brightness.INVALID.value, BlockTessellatorCache.mUnsetBlockValue)

proc resetToAir(self: var BlockTessellatorCache, region: BlockSource, pos: BlockPos) {.impl: "blocktessellatorcache_resetToAir".} =
  self.fill(region, pos, Brightness.MAX.value, Block.mAir)

proc getLightColor(self: var BlockTessellatorCache, pos: BlockPos): BrightnessPair {.impl: "blocktessellatorcache_getLightColor".} =
  let y = pos.y
  if y >= int32(self.region.maxHeight):
    return BrightnessPair(sky: Brightness.MAX, blk: Brightness.MIN)
  let idx = self.cellIndex(pos)
  let cached = self.lightColors[idx]
  if cached.blk.value != Brightness.INVALID.value and cached.sky.value != Brightness.INVALID.value:
    return cached
  var blk: Block
  if y < 0:
    blk = Block.mAir
  else:
    blk = self.blocks[idx]
    if blk == BlockTessellatorCache.mUnsetBlockValue:
      blk = self.region.getBlock(pos)
      self.blocks[idx] = unowned(blk)
  result = self.region.getLightColor(pos, Block.getLightEmission(blk.blockId))
  if result.sky.value == 0:
    if result.blk.value != 0:
      result.sky = Brightness(value: 0)
    elif blk.hasProperty(BlockProperty(2)):
      let below = BlockPos(x: pos.x, y: y -% 1, z: pos.z)
      var lower: Block
      if y < 1 or int32(self.region.maxHeight) < y:
        lower = Block.mAir
      else:
        let j = self.cellIndex(below)
        lower = self.blocks[j]
        if lower == BlockTessellatorCache.mUnsetBlockValue:
          lower = self.region.getBlock(below)
          self.blocks[j] = unowned(lower)
      result = self.region.getLightColor(below, Block.getLightEmission(lower.blockId))

proc getIndexFromPositionInArray(self: var BlockTessellatorCache, pos: BlockPos): int32 {.impl: "blocktessellatorcache_getIndexFromPositionInArray".} =
  pos.x *% 400 +% pos.y *% 20 +% pos.z

proc getPosInArray(self: var BlockTessellatorCache, pos: BlockPos): BlockPos {.impl: "blocktessellatorcache_getPosInArray".} =
  BlockPos(x: pos.x -% self.origin.x, y: pos.y -% self.origin.y, z: pos.z -% self.origin.z)

proc getBlock(self: var BlockTessellatorCache, pos: BlockPos): Block {.impl: "blocktessellatorcache_getBlock".} =
  let y = pos.y
  if y < 0 or int32(self.region.maxHeight) <= y:
    return Block.mAir
  let idx = self.cellIndex(pos)
  if self.blocks[idx] == BlockTessellatorCache.mUnsetBlockValue:
    self.blocks[idx] = unowned(self.region.getBlock(pos))
  self.blocks[idx]

proc getLightEmission(self: var BlockTessellatorCache, blk: Block): Brightness {.impl: "blocktessellatorcache_getLightEmission".} =
  Block.getLightEmission(blk.blockId)

proc setBlockAtPosition(self: var BlockTessellatorCache, blk: Block, pos: BlockPos) {.impl: "blocktessellatorcache_setBlockAtPosition".} =
  self.blocks[self.cellIndex(pos)] = unowned(blk)

proc getData(self: var BlockTessellatorCache, pos: BlockPos): uint8 {.impl: "blocktessellatorcache_getData".} =
  let y = pos.y
  if y < 0 and int32(self.region.maxHeight) <= y:
    return 0
  let idx = self.cellIndex(pos)
  result = self.data[idx]
  if result == 0xff:
    result = self.region.getData(pos)
    self.data[idx] = result
