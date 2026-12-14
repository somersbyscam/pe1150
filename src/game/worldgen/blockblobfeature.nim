import api
import game/worldgen/worldgentypes

proc construct(self: BlockBlobFeature, blockId: BlockID, radius: int32) {.impl: "blockblobfeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = 0
  self.radius = radius

proc place(self: BlockBlobFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "blockblobfeature_place".} =
  if not (3 < pos.y):
    return false
  var x = pos.x
  var z = pos.z
  var y = pos.y
  while true:
    let yb = y - 1
    if not region.isEmptyBlock(BlockPos(x: x, y: yb, z: z)):
      let id = region.getBlockID(BlockPos(x: x, y: yb, z: z)).value
      if id == Block.mGrass.blockId.value or id == Block.mDirt.blockId.value or id == Block.mStone.blockId.value:
        var rad = self.radius
        if rad < 0:
          return true
        let blk = FullBlock(id: self.blockId, data: self.blockData)
        var i = 0
        while true:
          let xr = cast[int32](random.genrand_int32() and 1) + rad
          let yr = cast[int32](random.genrand_int32() and 1) + self.radius
          let zr = cast[int32](random.genrand_int32() and 1) + self.radius
          let f = float32(yr + xr + zr) * 0.3330000042915344'f32 + 0.5'f32
          for xx in x - xr .. x + xr:
            for yy in y - yr .. y + yr:
              for dz in -zr .. zr:
                if not (float32(dz) * float32(dz) + (float32(yy - y) * float32(yy - y) +
                    float32(xx - x) * float32(xx - x)) > f * f):
                  discard self.setBlockAndData(region, BlockPos(x: xx, y: yy, z: z + dz), blk)
          let r1 = self.radius
          let m1 = cast[uint32](r1) * 2 + 2
          var a = 0'u32
          if m1 != 0:
            a = random.genrand_int32() mod m1
          let b = random.genrand_int32()
          let r2 = self.radius
          let m2 = cast[uint32](r2) * 2 + 2
          var c = 0'u32
          if m2 != 0:
            c = random.genrand_int32() mod m2
          rad = self.radius
          i = i + 1
          if i > 2: break
          x = cast[int32](cast[uint32](x) + cast[uint32](not r1) + a)
          y = y - cast[int32](b and 1)
          z = cast[int32](cast[uint32](z) + cast[uint32](not r2) + c)
          if rad < 0:
            return true
        return true
    y = yb
    if not (3 < yb): break
  false

proc destruct(self: BlockBlobFeature) {.impl: "blockblobfeature_destruct".} =
  discard
