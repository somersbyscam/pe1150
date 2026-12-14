import api
import game/worldgen/worldgentypes

proc place(self: ReedsFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "reedsfeature_place".} =
  for i in 0 ..< 0x14:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    let r3 = random.genrand_int32()
    let r4 = random.genrand_int32()
    let p = BlockPos(x: cast[int32]((r1 and 7) - (r2 and 7)) + pos.x, y: pos.y,
      z: cast[int32]((r3 and 7) - (r4 and 7)) + pos.z)
    if region.isEmptyBlock(p):
      let water = MaterialType(5)
      if region.getMaterial(BlockPos(x: p.x - 1, y: p.y - 1, z: p.z)).isType(water) or
          region.getMaterial(BlockPos(x: p.x + 1, y: p.y - 1, z: p.z)).isType(water) or
          region.getMaterial(BlockPos(x: p.x, y: p.y - 1, z: p.z - 1)).isType(water) or
          region.getMaterial(BlockPos(x: p.x, y: p.y - 1, z: p.z + 1)).isType(water):
        let q1 = random.genrand_int32()
        let q2 = random.genrand_int32()
        let h = cast[int32](q2 mod (q1 mod 3 + 1))
        var j = 0'i32
        while true:
          let q = BlockPos(x: p.x, y: p.y + j, z: p.z)
          if Block.mReeds.canSurvive(region, q):
            discard self.setBlockAndData(region, q, FullBlock(id: Block.mReeds.blockId, data: 0))
          let more = j <= h
          j = j + 1
          if not more: break
  true

proc destruct(self: ReedsFeature) {.impl: "reedsfeature_destruct".} =
  discard
