import api
import game/worldgen/worldgentypes

proc construct(self: SpruceFeature, placer: Entity) {.impl: "sprucefeature_construct".} =
  construct(TreeFeature(self), placer, 1, 1, false)

proc place(self: SpruceFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "sprucefeature_place".} =
  let r0 = random.genrand_int32()
  let height = cast[int32](r0 and 3) + 6
  if not self.prepareSpawn(region, pos, height):
    return false
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let r3 = random.genrand_int32()
  if self.placeTrunk(region, pos, random, height - cast[int32](r3 mod 3)) != 0:
    let r4 = random.genrand_int32()
    let maxR = cast[int32]((r2 and 1) or 2)
    var rad = cast[int32](r4 and 1)
    var start = 0'i32
    var limit = 1'i32
    let layers = height - cast[int32](r1 and 1)
    for i in 0'i32 ..< layers:
      let yy = (height - i) + pos.y
      for xx in pos.x - rad .. pos.x + rad:
        for zz in pos.z - rad .. pos.z + rad:
          if abs(xx - pos.x) == rad and rad >= 1 and abs(zz - pos.z) == rad:
            continue
          self.placeLeaf(region, BlockPos(x: xx, y: yy, z: zz))
      if rad < limit:
        rad = rad + 1
      else:
        let capped = maxR <= limit
        limit = limit + 1
        if capped: limit = maxR
        rad = start
        start = 1
  true

proc destruct(self: SpruceFeature) {.impl: "sprucefeature_destruct".} =
  discard
