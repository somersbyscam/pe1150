import api
import game/worldgen/worldgentypes

proc place(self: GlowStoneFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "glowstonefeature_place".} =
  if not region.isEmptyBlock(pos):
    return false
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value != Block.mNetherrack.blockId.value:
    return false
  let glow = Block.mGlowStone.blockId.value
  discard self.setBlockAndData(region, pos, FullBlock(id: Block.mGlowStone.blockId, data: 0))
  for i in 0 ..< 0x5dc:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    let r3 = random.genrand_int32()
    let r4 = random.genrand_int32()
    let r5 = random.genrand_int32()
    let q = BlockPos(x: cast[int32]((r4 and 7) - (r5 and 7)) + pos.x,
      y: pos.y - cast[int32](r3 mod 12),
      z: cast[int32]((r1 and 7) - (r2 and 7)) + pos.z)
    if region.getMaterial(q).isType(MaterialType(0)):
      var n = 0
      if region.getBlockID(BlockPos(x: q.x - 1, y: q.y, z: q.z)).value == glow: inc n
      if region.getBlockID(BlockPos(x: q.x + 1, y: q.y, z: q.z)).value == glow: inc n
      if region.getBlockID(BlockPos(x: q.x, y: q.y - 1, z: q.z)).value == glow: inc n
      if region.getBlockID(BlockPos(x: q.x, y: q.y + 1, z: q.z)).value == glow: inc n
      if region.getBlockID(BlockPos(x: q.x, y: q.y, z: q.z - 1)).value == glow: inc n
      if region.getBlockID(BlockPos(x: q.x, y: q.y, z: q.z + 1)).value == glow: inc n
      if n == 1:
        discard self.setBlockAndData(region, q, FullBlock(id: Block.mGlowStone.blockId, data: 0))
  true

proc destruct(self: GlowStoneFeature) {.impl: "glowstonefeature_destruct".} =
  discard
