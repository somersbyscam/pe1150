import api
import game/worldgen/worldgentypes

proc place(self: DesertWellFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "desertwellfeature_place".} =
  var p = pos
  while region.isEmptyBlock(p) and p.y > 2:
    p.y = p.y - 1
  if region.getBlockID(p).value != Block.mSand.blockId.value:
    return false
  for dx in -2'i32 .. 2'i32:
    for dz in -2'i32 .. 2'i32:
      if region.isEmptyBlock(BlockPos(x: p.x + dx, y: p.y - 1, z: p.z + dz)) and
          region.isEmptyBlock(BlockPos(x: p.x + dx, y: p.y - 2, z: p.z + dz)):
        return false
  let sandstone = FullBlock(id: Block.mSandStone.blockId, data: 0)
  let water = FullBlock(id: Block.mStillWater.blockId, data: 0)
  let slab = FullBlock(id: Block.mStoneSlab.blockId, data: 1)
  template put(dx, dy, dz: int32, blk: FullBlock) =
    discard self.setBlockAndData(region, BlockPos(x: p.x + dx, y: p.y + dy, z: p.z + dz), blk)
  for dx in -2'i32 .. 2'i32:
    for dz in -2'i32 .. 2'i32:
      put(dx, -1, dz, sandstone)
  for dx in -2'i32 .. 2'i32:
    for dz in -2'i32 .. 2'i32:
      put(dx, 0, dz, sandstone)
  put(0, 0, 0, water)
  put(-1, 0, 0, water)
  put(1, 0, 0, water)
  put(0, 0, -1, water)
  put(0, 0, 1, water)
  for dx in -2'i32 .. 2'i32:
    if dx == 2 or dx == -2:
      put(dx, 1, -2, sandstone)
      put(dx, 1, -1, sandstone)
      put(dx, 1, 0, sandstone)
      put(dx, 1, 1, sandstone)
    else:
      put(dx, 1, -2, sandstone)
    put(dx, 1, 2, sandstone)
  put(2, 1, 0, slab)
  put(-2, 1, 0, slab)
  put(0, 1, 2, slab)
  put(0, 1, -2, slab)
  for dx in -1'i32 .. 1'i32:
    put(dx, 4, -1, slab)
    if dx == 0:
      put(dx, 4, 0, sandstone)
    else:
      put(dx, 4, 0, slab)
    put(dx, 4, 1, slab)
  for dy in 1'i32 .. 3'i32:
    put(-1, dy, -1, sandstone)
    put(-1, dy, 1, sandstone)
    put(1, dy, -1, sandstone)
    put(1, dy, 1, sandstone)
  true

proc destruct(self: DesertWellFeature) {.impl: "desertwellfeature_destruct".} =
  discard
