import api
import game/worldgen/worldgentypes

proc place(self: CactusFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "cactusfeature_place".} =
  for i in 0 ..< 10:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p):
      let r1 = random.genrand_int32()
      let r2 = random.genrand_int32()
      let h = cast[int32](r2 mod (r1 mod 3 + 1))
      var j = 0'i32
      while true:
        let q = BlockPos(x: p.x, y: p.y + j, z: p.z)
        if Block.mCactus.canSurvive(region, q):
          discard self.setBlockAndData(region, q, FullBlock(id: Block.mCactus.blockId, data: 0))
        let more = j < h
        j = j + 1
        if not more: break
  true

proc destruct(self: CactusFeature) {.impl: "cactusfeature_destruct".} =
  discard
