import api
import game/worldgen/worldgentypes

proc construct(self: SandFeature, blockId: BlockID, radius: int32) {.impl: "sandfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = 0
  self.radius = radius

proc place(self: SandFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "sandfeature_place".} =
  if region.getMaterial(pos) != Material.getMaterial(MaterialType(5)):
    return false
  var r = 2'i32
  if cast[uint32](self.radius - 2) != 0:
    r = cast[int32](random.genrand_int32() mod cast[uint32](self.radius - 2)) + 2
  let dirt = Block.mDirt.blockId.value
  let grass = Block.mGrass.blockId.value
  let blk = FullBlock(id: self.blockId, data: self.blockData)
  var x = pos.x - r
  while x != r + 1 + pos.x:
    var z = pos.z - r
    while z != r + 1 + pos.z:
      if cast[uint32]((z - pos.z) * (z - pos.z) + (x - pos.x) * (x - pos.x)) <= cast[uint32](r * r):
        for dy in -2'i32 .. 2'i32:
          let p = BlockPos(x: x, y: pos.y + dy, z: z)
          let id = region.getBlockID(p).value
          if id == dirt or id == grass:
            discard self.setBlockAndData(region, p, blk)
      z = z + 1
    x = x + 1
  true

proc destruct(self: SandFeature) {.impl: "sandfeature_destruct".} =
  discard
