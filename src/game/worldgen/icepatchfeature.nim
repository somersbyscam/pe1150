import api
import game/worldgen/worldgentypes

proc construct(self: IcePatchFeature, radius: int32) {.impl: "icepatchfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = Block.mPackedIce.blockId
  self.blockData = 0
  self.radius = radius

proc place(self: IcePatchFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "icepatchfeature_place".} =
  var p = pos
  while region.isEmptyBlock(p) and p.y > 2:
    p.y = p.y - 1
  let id = region.getBlockID(p).value
  let snow = Block.mSnow.blockId.value
  if not (id == snow and id != Block.mPackedIce.blockId.value):
    return false
  var r = 2'i32
  if cast[uint32](self.radius - 2) != 0:
    r = cast[int32](random.genrand_int32() mod cast[uint32](self.radius - 2)) + 2
  let blk = FullBlock(id: self.blockId, data: self.blockData)
  var x = p.x - r
  while x != r + 1 + p.x:
    var z = p.z - r
    while z != r + 1 + p.z:
      if cast[uint32]((z - p.z) * (z - p.z) + (x - p.x) * (x - p.x)) <= cast[uint32](r * r):
        for dy in -1'i32 .. 1'i32:
          let q = BlockPos(x: x, y: p.y + dy, z: z)
          let b = region.getBlockID(q).value
          if b == Block.mDirt.blockId.value or b == snow or b == Block.mIce.blockId.value:
            discard self.setBlockAndData(region, q, blk)
      z = z + 1
    x = x + 1
  true

proc destruct(self: IcePatchFeature) {.impl: "icepatchfeature_destruct".} =
  discard
