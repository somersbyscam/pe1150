import api
import game/worldgen/worldgentypes

proc construct(self: SwampTreeFeature) {.impl: "swamptreefeature_construct".} =
  construct(TreeFeature(self), nil, 0, 0, false)

proc place(self: SwampTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "swamptreefeature_place".} =
  let x = pos.x
  let z = pos.z
  var y = pos.y
  let r = cast[int32](random.genrand_int32() and 3)
  var top: int32
  while true:
    while true:
      top = y
      y = top - 1
      if not region.getMaterial(BlockPos(x: x, y: y, z: z)).isType(MaterialType(5)): break
    if region.getBlockID(BlockPos(x: x, y: y, z: z)).value != Block.mLog.blockId.value: break
  if not (0 < top):
    return false
  let h = r + 5
  let topY = top + h
  if not (topY < int32(region.maxHeight)):
    return false
  var ok = true
  for yy in top ..< top + r + 7:
    var rr = if r + top + 4 <= yy: 3'i32 else: 1'i32
    if yy == top: rr = 0
    if ok:
      block layer:
        for xx in x - rr .. x + rr:
          for zz in z - rr .. z + rr:
            if yy < 0 or int32(region.maxHeight) <= yy:
              ok = false
              break layer
            let b = region.getBlock(BlockPos(x: xx, y: yy, z: zz))
            if not b.isType(Block.mLog) and not self.isFree(b.getMaterial()):
              if not b.getMaterial().isType(MaterialType(5)):
                ok = false
                break layer
              ok = yy <= top
              if not ok: break layer
  if not ok:
    return false
  let ground = region.getBlockID(BlockPos(x: x, y: y, z: z)).value
  if not ((ground == Block.mGrass.blockId.value or ground == Block.mDirt.blockId.value) and
      top < (-6 - r) + int32(region.maxHeight)):
    return false
  discard self.setBlockAndData(region, BlockPos(x: x, y: y, z: z), FullBlock(id: Block.mDirt.blockId, data: 0))
  let leafStart = r + 2 + top
  for yy in leafStart .. topY:
    let rad = 2 - ((yy - topY) div 2)
    for xx in x - rad .. x + rad:
      for zz in z - rad .. z + rad:
        if abs(xx - x) == rad and abs(zz - z) == rad:
          let c = random.genrand_int32()
          if not (yy != topY and (c and 1) != 0):
            continue
        let q = BlockPos(x: xx, y: yy, z: zz)
        if not region.isSolidBlockingBlock(q):
          discard self.setBlockAndData(region, q, FullBlock(id: Block.mLeaves.blockId, data: 0))
  for i in 0'i32 ..< h:
    let q = BlockPos(x: x, y: top + i, z: z)
    let mat = region.getMaterial(q)
    if self.isFree(mat) or mat.isType(MaterialType(5)):
      discard self.setBlockAndData(region, q, FullBlock(id: Block.mLog.blockId, data: 0))
  for yy in leafStart .. topY:
    let rad = 2 - ((yy - topY) div 2)
    for xx in x - rad .. x + rad:
      for zz in z - rad .. z + rad:
        if region.getMaterial(BlockPos(x: xx, y: yy, z: zz)).isType(MaterialType(7)):
          let west = BlockPos(x: xx - 1, y: yy, z: zz)
          let east = BlockPos(x: xx + 1, y: yy, z: zz)
          let north = BlockPos(x: xx, y: yy, z: zz - 1)
          let south = BlockPos(x: xx, y: yy, z: zz + 1)
          if (random.genrand_int32() and 3) == 0 and region.getMaterial(west).isType(MaterialType(0)):
            self.addVine(region, west, rawInt(VineBlock.VINE_EAST))
          if (random.genrand_int32() and 3) == 0 and region.getMaterial(east).isType(MaterialType(0)):
            self.addVine(region, east, rawInt(VineBlock.VINE_WEST))
          if (random.genrand_int32() and 3) == 0 and region.getMaterial(north).isType(MaterialType(0)):
            self.addVine(region, north, rawInt(VineBlock.VINE_SOUTH))
          if (random.genrand_int32() and 3) == 0 and region.getMaterial(south).isType(MaterialType(0)):
            self.addVine(region, south, rawInt(VineBlock.VINE_NORTH))
  true

proc addVine(self: SwampTreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "swamptreefeature_addVine".} =
  let blk = FullBlock(id: Block.mVine.blockId, data: cast[uint8](a2 and 0xff))
  var p = pos
  discard self.setBlockAndData(region, p, blk)
  p.y = p.y - 1
  if region.getMaterial(p).isType(MaterialType(0)):
    var n = 4
    while true:
      discard self.setBlockAndData(region, p, blk)
      p.y = p.y - 1
      let air = region.getMaterial(p).isType(MaterialType(0))
      if n < 2:
        return
      n = n - 1
      if not air: break

proc destruct(self: SwampTreeFeature) {.impl: "swamptreefeature_destruct".} =
  discard
