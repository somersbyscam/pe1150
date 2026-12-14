import api

proc construct(self: MushroomBlock, name: string, id: int32) {.impl: "mushroomblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setVisualShape(self, Vec3(x: 0.3, y: 0, z: 0.3), Vec3(x: 0.7, y: 0.4, z: 0.7))
  self.setTicking(true)
  self.renderLayer = BlockRenderLayer(6)

proc tick(self: MushroomBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "mushroomblock_tick".} =
  if a2.genrand_int32() mod 0x19 != 0:
    return
  var x = a1.x
  var y = a1.y
  var z = a1.z
  var count = 5
  var ix = a1.x - 4
  while true:
    var iz = a1.z - 4
    while true:
      var iy = a1.y - 2
      while true:
        inc iy
        if a0.getBlockID(ix, iy, iz).value == self.blockId.value:
          if count < 2:
            return
          dec count
        if iy > a1.y:
          break
      let more = iz < a1.z + 4
      inc iz
      if not more:
        break
    let more = ix < a1.x + 4
    inc ix
    if not more:
      break
  var r0 = a2.genrand_int32()
  var r1 = a2.genrand_int32()
  var r2 = a2.genrand_int32()
  var ny = cast[int32](r1 and 1) + a1.y - cast[int32](r2 and 1)
  var r3 = a2.genrand_int32()
  var nz = a1.z - 1 + cast[int32](r3 mod 3)
  var nx = a1.x - 1 + cast[int32](r0 mod 3)
  var empty = a0.isEmptyBlock(nx, ny, nz)
  for i in 0 .. 3:
    if empty and self.canSurvive(a0, BlockPos(x: nx, y: ny, z: nz)):
      z = nz
      x = nx
      y = ny
    r0 = a2.genrand_int32()
    r1 = a2.genrand_int32()
    r2 = a2.genrand_int32()
    ny = cast[int32](r1 and 1) + y - cast[int32](r2 and 1)
    r3 = a2.genrand_int32()
    nz = z - 1 + cast[int32](r3 mod 3)
    nx = x - 1 + cast[int32](r0 mod 3)
    empty = a0.isEmptyBlock(nx, ny, nz)
  if empty and self.canSurvive(a0, BlockPos(x: nx, y: ny, z: nz)):
    discard a0.setBlock(nx, ny, nz, self.blockId, 3)

proc mayPlace(self: MushroomBlock, a0: BlockSource, a1: BlockPos, a2: int8): bool {.impl: "mushroomblock_mayPlace".} =
  if not Block_mayPlace(self, a0, a1, a2):
    return false
  self.canSurvive(a0, a1)

proc mayPlaceOn(self: MushroomBlock, other: Block): bool {.impl: "mushroomblock_mayPlaceOn".} =
  Block.mSolid[other.blockId.value]

proc canSurvive(self: MushroomBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "mushroomblock_canSurvive".} =
  if a1.y < 0 or a1.y >= int32(a0.maxHeight):
    return false
  let below = a0.getBlock(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z))
  if below.isType(Block.mPodzol) or below.isType(Block.mMycelium):
    return true
  if a0.getRawBrightness(a1, true).value <= 12:
    return self.mayPlaceOn(below)
  false

proc onFertilized(self: MushroomBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "mushroomblock_onFertilized".} =
  if not region.getLevel2().isClientSide():
    let r = region.getLevel2().getRandom().genrand_int32()
    if not (float32(float64(r) * 2.3283064365386963e-10) >= 0.4'f32):
      self.growTree(region, pos, region.getLevel2().getRandom())
  true

proc growTree(self: MushroomBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "mushroomblock_growTree".} =
  discard region.removeBlock(pos.x, pos.y, pos.z)
  if not self.isType(Block.mBrownMushroom) and not self.isType(Block.mRedMushroom):
    return
  let feature = newHugeMushroomFeature(int32(Block(self) != Block.mBrownMushroom))
  if not HugeMushroomFeature_place(feature, region, pos, random):
    discard region.setBlockAndData(pos, self.blockId, region.getData(pos), 3, nil)

proc destruct(self: MushroomBlock) {.impl: "mushroomblock_destruct".} =
  Block_destruct(self)
