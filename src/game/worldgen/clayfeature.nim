import api
import game/worldgen/worldgentypes

proc construct(self: ClayFeature, radius: int32) {.impl: "clayfeature_construct".} =
  construct(Feature(self), nil)
  self.radius = radius

proc place(self: ClayFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "clayfeature_place".} =
  let b = region.getBlock(pos)
  if not b.getMaterial().isType(MaterialType(5)) and not b.isType(Block.mClay):
    return false
  var r = 2'i32
  if cast[uint32](self.radius - 2) != 0:
    r = cast[int32](random.genrand_int32() mod cast[uint32](self.radius - 2)) + 2
  let dirt = Block.mDirt.blockId.value
  var x = pos.x - r
  while x != r + 1 + pos.x:
    var z = pos.z - r
    while z != r + 1 + pos.z:
      if cast[uint32]((z - pos.z) * (z - pos.z) + (x - pos.x) * (x - pos.x)) <= cast[uint32](r * r):
        for dy in -1'i32 .. 1'i32:
          let p = BlockPos(x: x, y: pos.y + dy, z: z)
          if region.getBlockID(p).value == dirt:
            discard self.setBlockAndData(region, p, FullBlock(id: Block.mClay.blockId, data: 0))
      z = z + 1
    x = x + 1
  true

proc destruct(self: ClayFeature) {.impl: "clayfeature_destruct".} =
  discard
