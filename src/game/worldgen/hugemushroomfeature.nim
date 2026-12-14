import api
import game/worldgen/worldgentypes

proc construct(self: HugeMushroomFeature) {.impl: "hugemushroomfeature_construct".} =
  construct(Feature(self), nil)
  self.forcedType = -1

proc construct(self: HugeMushroomFeature, forcedType: int32) {.impl: "hugemushroomfeature_constructV2".} =
  construct(Feature(self), nil)
  self.forcedType = forcedType

proc place(self: HugeMushroomFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "hugemushroomfeature_place".} =
  let x = pos.x
  let z = pos.z
  var y = pos.y
  var kind = self.forcedType
  if kind < 0:
    kind = cast[int32](random.genrand_int32() and 1)
  let ra = random.genrand_int32()
  let rb = random.genrand_int32()
  var h = cast[int32]((ra mod 3) or 4) shl (if rb mod 12 == 0: 1 else: 0)
  if y < 1:
    return false
  if int32(region.maxHeight) <= y + 1 + h:
    return false
  for yy in y ..< y + h + 2:
    let r = if y + 3 < yy: 3'i32 else: 0'i32
    for xx in x - r .. x + r:
      for zz in z - r .. z + r:
        if not (yy < int32(region.maxHeight)):
          return false
        let mat = region.getMaterial(BlockPos(x: xx, y: yy, z: zz))
        if not (mat.isType(MaterialType(0)) or mat.isType(MaterialType(7))):
          return false
  let below = region.getBlockID(BlockPos(x: x, y: y - 1, z: z))
  if not self.canSurvive(below):
    let biome = region.getBiome(pos)
    if int32(biome.getBiomeType()) != 0xf:
      return false
    let b2 = region.getBlockID(BlockPos(x: x, y: y - 2, z: z))
    let b3 = region.getBlockID(BlockPos(x: x, y: y - 3, z: z))
    if below.value != Block.mStillWater.blockId.value:
      return false
    if not (self.canSurvive(b2) or (b2.value == below.value and self.canSurvive(b3))):
      return false
    let d = if b2.value == below.value: 2'i32 else: 1'i32
    y = y - d
    h = h + d
  let top = y + h
  let cap = BlockID(value: Block.mBrownMushroomBlock.blockId.value + cast[uint8](kind))
  var yy = if kind == 1: top - 3 else: top
  while true:
    var rad = if yy < top: 2'i32 else: 1'i32
    if kind == 0:
      rad = 3
    let inner = rad - 1
    let x0 = x - rad
    let x1 = x + rad
    let z0 = z - rad
    let z1 = z + rad
    for xx in x0 .. x1:
      for zz in z0 .. z1:
        var c = (if xx != x0: 2'i32 else: 1'i32)
        if zz != z0:
          c = (if xx != x0: 5'i32 else: 4'i32)
        if xx == x1: c = c + 1
        var v = if zz == z1: c + 3 else: c
        var data = -1'i32
        if kind == 0 or yy < top:
          if (xx != x0 and xx != x1) or (zz != z0 and zz != z1):
            if zz == z0 and xx == x - inner: v = 1
            if xx == x0 and zz == z - inner: v = 1
            if zz == z0 and xx == x + inner: v = 3
            if xx == x1 and zz == z - inner: v = 3
            if zz == z1 and xx == x - inner: v = 7
            if xx == x0 and zz == z + inner: v = 7
            if zz == z1 and xx == x + inner: v = 9
            if xx == x1 and zz == z + inner:
              data = 9
          else:
            continue
        if data < 0:
          if v != 0 and (v != 5 or top <= yy):
            data = v
          elif h - 1 + y <= y:
            data = 0
          else:
            continue
        let q = BlockPos(x: xx, y: yy, z: zz)
        if not region.isSolidBlockingBlock(q):
          discard self.setBlockAndData(region, q, FullBlock(id: cap, data: cast[uint8](data)))
    if yy == top:
      break
    yy = yy + 1
  for i in 0'i32 ..< h:
    let q = BlockPos(x: x, y: y + i, z: z)
    if not region.isSolidBlockingBlock(q):
      discard self.setBlockAndData(region, q, FullBlock(id: cap, data: 10))
  true

proc canSurvive(self: HugeMushroomFeature, blockId: BlockID): bool {.impl: "hugemushroomfeature_canSurvive".} =
  let c = blockId.value
  c == Block.mDirt.blockId.value or c == Block.mGrass.blockId.value or
    c == Block.mMycelium.blockId.value or c == Block.mPodzol.blockId.value

proc destruct(self: HugeMushroomFeature) {.impl: "hugemushroomfeature_destruct".} =
  discard
