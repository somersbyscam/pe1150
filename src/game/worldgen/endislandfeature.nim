import api
import game/worldgen/worldgentypes

proc place(self: EndIslandFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "endislandfeature_place".} =
  var size = float32((random.genrand_int32() mod 3) or 4)
  var dy = 0'i32
  while true:
    let neg = -size
    var lo = ftoi(neg)
    if neg < float32(lo): lo = lo -% 1
    var hi = ftoi(size)
    if zfNe(float32(hi), size): hi = hi + 1
    for dx in lo .. hi:
      for dz in lo .. hi:
        if not (float32(dz * dz + dx * dx) > (size + 1.0'f32) * (size + 1.0'f32)):
          discard self.setBlockAndData(region, BlockPos(x: pos.x + dx, y: pos.y + dy, z: pos.z + dz),
            FullBlock(id: Block.mEndStone.blockId, data: 0))
    size = (size + -0.5'f32) - float32(random.genrand_int32() and 1)
    dy = dy - 1
    if not (0.5'f32 < size): break
  true

proc destruct(self: EndIslandFeature) {.impl: "endislandfeature_destruct".} =
  discard
