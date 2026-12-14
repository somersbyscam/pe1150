import api
import game/worldgen/worldgentypes

proc construct(self: SavannaTreeFeature, placer: Entity) {.impl: "savannatreefeature_construct".} =
  construct(TreeFeature(self), placer, 0, 0, false)

proc place(self: SavannaTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "savannatreefeature_place".} =
  let ra = random.genrand_int32()
  let rb = random.genrand_int32()
  let h = cast[int32](ra mod 3 + 5 + rb mod 3)
  if not self.prepareSpawn(region, pos, h):
    return false
  if not (pos.y < (not h) + int32(region.maxHeight)):
    return false
  var lastY = 0'i32
  discard self.placeBlock(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), FullBlock(id: Block.mDirt.blockId, data: 0))
  let dir = int(random.genrand_int32() and 3)
  let bend = h - cast[int32](random.genrand_int32() and 3)
  var lean = cast[int32]((random.genrand_int32() mod 3) xor 3)
  var x = pos.x
  var z = pos.z
  let log = FullBlock(id: Block.mLog2.blockId, data: 0)
  for i in 0'i32 ..< h:
    if bend - 1 <= i and 0 < lean:
      x = x + Direction.STEP_X[dir]
      z = z + Direction.STEP_Z[dir]
      lean = lean - 1
    let p = BlockPos(x: x, y: pos.y + i, z: z)
    if self.isFree(region.getMaterial(p)):
      discard self.placeBlock(region, p, log)
      lastY = pos.y + i
  for dx in -1'i32 .. 1'i32:
    for dz in -1'i32 .. 1'i32:
      self.placeLeafAt(region, BlockPos(x: x + dx, y: lastY + 1, z: z + dz))
  self.placeLeafAt(region, BlockPos(x: x + 2, y: lastY + 1, z: z))
  self.placeLeafAt(region, BlockPos(x: x - 2, y: lastY + 1, z: z))
  self.placeLeafAt(region, BlockPos(x: x, y: lastY + 1, z: z + 2))
  self.placeLeafAt(region, BlockPos(x: x, y: lastY + 1, z: z - 2))
  for dx in -3'i32 .. 3'i32:
    for dz in -3'i32 .. 3'i32:
      if abs(dx) == 3 and abs(dz) == 3:
        continue
      self.placeLeafAt(region, BlockPos(x: x + dx, y: lastY, z: z + dz))
  x = pos.x
  z = pos.z
  let dir2 = int(random.genrand_int32() and 3)
  if dir2 != dir:
    var start = (bend - 2) - cast[int32](random.genrand_int32() and 1)
    var cnt = cast[int32](random.genrand_int32() mod 3) + 1
    if start < h:
      var last2 = 0'i32
      while true:
        if 0 < start:
          x = x + Direction.STEP_X[dir2]
          z = z + Direction.STEP_Z[dir2]
          let p = BlockPos(x: x, y: pos.y + start, z: z)
          if self.isFree(region.getMaterial(p)):
            discard self.placeBlock(region, p, log)
            last2 = pos.y + start
        start = start + 1
        if not (start < h): break
        let more = 1 < cnt
        cnt = cnt - 1
        if not more: break
      if 0 < last2:
        for dx in -1'i32 .. 1'i32:
          for dz in -1'i32 .. 1'i32:
            self.placeLeafAt(region, BlockPos(x: x + dx, y: last2 + 1, z: z + dz))
        for dx in -2'i32 .. 2'i32:
          for dz in -2'i32 .. 2'i32:
            if abs(dx) == 2 and abs(dz) == 2:
              continue
            self.placeLeafAt(region, BlockPos(x: x + dx, y: last2, z: z + dz))
  true

proc placeLeafAt(self: SavannaTreeFeature, region: BlockSource, pos: BlockPos) {.impl: "savannatreefeature_placeLeafAt".} =
  if self.isFree(region.getMaterial(pos)):
    discard self.setBlockAndData(region, pos, FullBlock(id: Block.mLeaves2.blockId, data: 0))

proc destruct(self: SavannaTreeFeature) {.impl: "savannatreefeature_destruct".} =
  discard
