import gamemath
import api
import game/worldgen/worldgentypes

proc place(self: IceSpikeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "icespikefeature_place".} =
  var p = pos
  while region.isEmptyBlock(p) and 2 < p.y:
    p.y = p.y - 1
  if region.getBlockID(p).value != Block.mSnow.blockId.value:
    return false
  p.y = p.y + cast[int32](random.genrand_int32() and 3)
  let height = (random.genrand_int32() and 3) + 7
  let width = (random.genrand_int32() and 1) + (height shr 2)
  if 1 < width and random.genrand_int32() mod 0x3c == 0:
    p.y = p.y + 10 + cast[int32](random.genrand_int32() mod 0x1e)
  let packed = FullBlock(id: Block.mPackedIce.blockId, data: 0)
  for i in 0'i32 ..< cast[int32](height):
    let f = (1.0'f32 - float32(i) / float32(height)) * float32(width)
    let c = ftoi(ceil(f))
    for dx in -c .. c:
      let fx = float32(abs(dx)) + -0.25'f32
      for dz in -c .. c:
        var inside = dz == 0 and dx == 0
        if not inside:
          let fz = float32(abs(dz)) + -0.25'f32
          inside = not (fz * fz + fx * fx > f * f)
        if not inside:
          continue
        if not (dz != c and dz != -c and dx != c and dx != -c):
          if random.nextFloat() > 0.75'f32:
            continue
        let q = BlockPos(x: p.x + dx, y: p.y + i, z: p.z + dz)
        if self.isValidPlaceBlock(region.getBlockID(q)):
          discard self.setBlockAndData(region, q, packed)
        if 1 < c and i != 0:
          let q2 = BlockPos(x: p.x + dx, y: p.y - i, z: p.z + dz)
          if self.isValidPlaceBlock(region.getBlockID(q2)):
            discard self.setBlockAndData(region, q2, packed)
  var w = 1'i32
  if cast[int32](width - 1) < 2:
    w = cast[int32](width - 1)
  if width == 0:
    w = 0
  for dx in -w .. w:
    for dz in -w .. w:
      var q = BlockPos(x: p.x + dx, y: p.y - 1, z: p.z + dz)
      var n = 0x32'i32
      if abs(dx) == 1 and abs(dz) == 1:
        n = cast[int32](random.genrand_int32() mod 5)
      while 0x32 < q.y:
        let id = region.getBlockID(q)
        if not self.isValidPlaceBlock(id) and id.value != Block.mPackedIce.blockId.value:
          break
        discard self.setBlockAndData(region, q, packed)
        q.y = q.y - 1
        if n < 2:
          q.y = q.y - cast[int32](random.genrand_int32() mod 5) - 1
          n = cast[int32](random.genrand_int32() mod 5)
        else:
          n = n - 1
  true

proc isValidPlaceBlock(self: IceSpikeFeature, blockId: BlockID): bool {.impl: "icespikefeature_isValidPlaceBlock".} =
  let c = blockId.value
  c == Block.mAir.blockId.value or c == Block.mDirt.blockId.value or
    c == Block.mSnow.blockId.value or c == Block.mIce.blockId.value

proc destruct(self: IceSpikeFeature) {.impl: "icespikefeature_destruct".} =
  discard
