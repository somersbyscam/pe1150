import api
import game/worldgen/worldgentypes

proc construct(self: LakeFeature, blockId: BlockID) {.impl: "lakefeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.emptyBlockId = BlockID(value: 0)

proc construct(self: LakeFeature, blockId: BlockID, emptyBlockId: BlockID) {.impl: "lakefeature_constructV2".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.emptyBlockId = emptyBlockId

proc place(self: LakeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "lakefeature_place".} =
  let px = pos.x - 8
  let pz = pos.z - 8
  var y = pos.y
  if 0 < y:
    while true:
      if not region.isEmptyBlock(BlockPos(x: px, y: y, z: pz)):
        break
      let more = 1 < y
      y = y - 1
      if not more: break
  let py = y - 4
  var grid: array[0x800, bool]
  let blobs = cast[int32]((random.genrand_int32() and 3) or 4)
  for b in 0 ..< blobs:
    let fa = random.nextFloat()
    let fb = random.nextFloat()
    let fc = random.nextFloat()
    let xs = fa * 3.0'f32
    let xc0 = 13.5'f32 - xs
    let ys2 = fb + fb
    let yc0 = 5.0'f32 - ys2
    let zs = fc * 3.0'f32
    let zc0 = 13.5'f32 - zs
    let xc = random.nextFloat() * xc0
    let yc = random.nextFloat() * yc0
    let zc = random.nextFloat() * zc0
    let inv = 1.0'f32 / (ys2 + 1.0'f32)
    var t: array[7, float32]
    for k in 1 .. 6:
      let v = (float32(k) - yc) * inv
      t[k] = v * v
    let xdiv = xs + 1.5'f32
    let zdiv = zs + 1.5'f32
    for xx in 1'i32 .. 14'i32:
      let dx = (float32(xx) - xc) / xdiv
      let dx2 = dx * dx
      for zz in 1'i32 .. 14'i32:
        let dz = (float32(zz) - zc) / zdiv
        let d = dz * dz + dx2
        for k in 1 .. 6:
          if not (d + t[k] >= 1.0'f32):
            grid[(int(xx) * 16 + int(zz)) * 8 + k] = true
  for x in 0'i32 ..< 16:
    for z in 0'i32 ..< 16:
      for yy in 0'i32 ..< 8:
        if self.check(BlockPos(x: x, y: yy, z: z), addr grid[0]):
          let p = BlockPos(x: px + x, y: py + yy, z: pz + z)
          let mat = region.getMaterial(p)
          if yy < 4:
            if not mat.isSolid() and region.getBlockID(p).value != self.blockId.value:
              return false
          elif mat.isLiquid():
            return false
  for x in 0'i32 ..< 16:
    for z in 0'i32 ..< 16:
      for yy in 0'i32 ..< 8:
        if grid[(int(x) * 16 + int(z)) * 8 + int(yy)]:
          let id = if 3 < yy: self.emptyBlockId else: self.blockId
          discard self.setBlockAndData(region, BlockPos(x: px + x, y: py + yy, z: pz + z), FullBlock(id: id, data: 0))
  for x in 0'i32 ..< 16:
    for z in 0'i32 ..< 16:
      for yy in 4'i32 ..< 8:
        if grid[(int(x) * 16 + int(z)) * 8 + int(yy)]:
          let below = BlockPos(x: px + x, y: py + yy - 1, z: pz + z)
          if region.getBlockID(below).value == Block.mDirt.blockId.value:
            let light = region.getBrightnessPair(BlockPos(x: px + x, y: py + yy, z: pz + z))
            if cast[uint8](light.sky) != 0:
              discard self.setBlockAndData(region, below, FullBlock(id: Block.mGrass.blockId, data: 0))
  if Block.mBlocks[self.blockId.value].getMaterial().isType(MaterialType(6)):
    for x in 0'i32 ..< 16:
      for z in 0'i32 ..< 16:
        for yy in 0'i32 ..< 8:
          if self.check(BlockPos(x: x, y: yy, z: z), addr grid[0]) and
              (yy < 4 or (random.genrand_int32() and 1) != 0):
            let p = BlockPos(x: px + x, y: py + yy, z: pz + z)
            if region.getMaterial(p).isSolid():
              discard self.setBlockAndData(region, p, FullBlock(id: Block.mStone.blockId, data: 0))
  true

proc check(self: LakeFeature, pos: BlockPos, grid: ptr bool): bool {.impl: "lakefeature_check".} =
  let g = cast[ptr UncheckedArray[bool]](grid)
  let idx = (int(pos.x) * 16 + int(pos.z)) * 8 + int(pos.y)
  if g[idx]:
    return false
  if pos.x < 0xf and g[idx + 0x80]:
    return true
  if 0 < pos.x and g[idx - 0x80]:
    return true
  if pos.z < 0xf and g[idx + 8]:
    return true
  if 0 < pos.z and g[idx - 8]:
    return true
  if pos.y < 7 and g[idx + 1]:
    return true
  if 0 < pos.y and g[idx - 1]:
    return true
  false

proc destruct(self: LakeFeature) {.impl: "lakefeature_destruct".} =
  discard
