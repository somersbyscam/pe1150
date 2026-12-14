import api
import game/blocks/blockstypes

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: StemBlock, name: string, id: int32, a2: Block) {.impl: "stemblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  self.fruit = a2
  Block_setTicking(self, true)
  self.setVisualShape(Vec3(x: 0.375'f32, y: 0'f32, z: 0.375'f32), Vec3(x: 0.625'f32, y: 0.25'f32, z: 0.625'f32))
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc mayPlaceOn(self: StemBlock, other: Block): bool {.impl: "stemblock_mayPlaceOn".} =
  other.isType(Block.mFarmland)

proc tick(self: StemBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "stemblock_tick".} =
  BushBlock_tick(self, a0, a1, a2)
  let light = a0.getRawBrightness(BlockPos(x: a1.x, y: a1.y + 1, z: a1.z), true).value
  if int32(light) < int32(Brightness.MAX.value) - 6:
    return
  let n = ftoi(25.0'f32 / self.getGrowthSpeed(a0, a1)) +% 1
  if n != 0:
    if a2.genrand_int32() mod cast[uint32](n) != 0:
      return
  var full = a0.getBlockAndData(a1)
  let growth = blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), full.data)
  if growth <= 6:
    full.data = blockStateInsert(self.getBlockState(BlockStateBlockStates(0x11)), full.data, growth + 1)
    discard a0.setBlockAndData(a1, full, 3, nil)
    return
  let fruitId = self.fruit.blockId.value
  if a0.getBlockID(BlockPos(x: a1.x - 1, y: a1.y, z: a1.z)).value == fruitId or
      a0.getBlockID(BlockPos(x: a1.x + 1, y: a1.y, z: a1.z)).value == fruitId or
      a0.getBlockID(BlockPos(x: a1.x, y: a1.y, z: a1.z - 1)).value == fruitId or
      a0.getBlockID(BlockPos(x: a1.x, y: a1.y, z: a1.z + 1)).value == fruitId:
    return
  for i in 0 ..< 4:
    var p = a1
    case i
    of 0: dec p.x
    of 1: inc p.x
    of 2: dec p.z
    else: inc p.z
    let below = a0.getBlockID(BlockPos(x: p.x, y: p.y - 1, z: p.z)).value
    let cur = a0.getBlockID(p).value
    if cur == BlockID.AIR.value and (below == Block.mFarmland.blockId.value or below == Block.mDirt.blockId.value or below == Block.mGrass.blockId.value):
      discard a0.setBlock(p.x, p.y, p.z, self.fruit.blockId, 3)
      return

proc getGrowthSpeed(self: StemBlock, region: BlockSource, pos: BlockPos): float32 {.impl: "stemblock_getGrowthSpeed".} =
  let own = self.blockId.value
  let n = region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value
  let s = region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value
  let w = region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value
  let e = region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value
  let nw = region.getBlockID(pos.x - 1, pos.y, pos.z - 1).value
  let ne = region.getBlockID(pos.x + 1, pos.y, pos.z - 1).value
  let se = region.getBlockID(pos.x + 1, pos.y, pos.z + 1).value
  let sw = region.getBlockID(pos.x - 1, pos.y, pos.z + 1).value
  let diag = nw == own or ne == own or se == own or sw == own
  var speed = 1'f32
  let farm = Block.mFarmland
  for xx in pos.x - 1 .. pos.x + 1:
    for zz in pos.z - 1 .. pos.z + 1:
      var r = 0'f32
      if region.getBlockID(xx, pos.y - 1, zz).value == farm.blockId.value:
        let wet = stateGet(farm.getBlockState(BlockStateBlockStates(0x16)), region.getData(xx, pos.y - 1, zz))
        r = if wet > 0: 3'f32 else: 1'f32
      var adj = r
      if zz != pos.z:
        adj = r * 0.25'f32
      if xx != pos.x:
        adj = r * 0.25'f32
      speed = speed + adj
  if diag or ((w == own or e == own) and (n == own or s == own)):
    speed = speed * 0.5'f32
  speed

proc getGrowth(self: StemBlock, a0: uint8): uint32 {.impl: "stemblock_getGrowth".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0x11)), a0)

proc getColor(self: StemBlock, a0: int32): int32 {.impl: "stemblock_getColor".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x11)), a0 and 0xff)
  cast[int32](((v * 0xfffffff8'u32 + 0xff'u32) * 0x100'u32) or (v shl 0x15) or (v shl 2))

proc getColor(self: StemBlock, a0: BlockSource, a1: BlockPos): int32 {.impl: "stemblock_getColorV2".} =
  self.getColor(int32(a0.getData(a1)))

proc getColor(self: StemBlock, a0: BlockSource, a1: BlockPos, a2: uint8): int32 {.impl: "stemblock_getColorV3".} =
  self.getColor(int32(a2))

proc getVisualShape(self: StemBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "stemblock_getVisualShape".} =
  let h = float32(int32(stateGet(self.getBlockState(BlockStateBlockStates(0x11)), aux)) * 2 + 2) * 0.0625'f32
  bufferAABB.set(Vec3(x: 0.375'f32, y: 0'f32, z: 0.375'f32), Vec3(x: 0.625'f32, y: h, z: 0.625'f32))
  bufferAABB

proc getConnectDir(self: StemBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "stemblock_getConnectDir".} =
  let data = region.getData(pos)
  if stateGet(self.getBlockState(BlockStateBlockStates(0x11)), data) <= 6:
    return -1
  let fruit = self.fruit.blockId.value
  if region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value == fruit:
    return 0
  if region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value == fruit:
    return 1
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value == fruit:
    return 2
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value == fruit:
    return 3
  -1

proc spawnResources(self: StemBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "stemblock_spawnResources".} =
  Block_spawnResources(self, a0, a1, a2, a3, 0)
  let level = a0.getLevel2()
  if not level.isClientSide():
    let seed = if self.fruit.isType(Block.mMelon): Item.mSeeds_melon else: Item.mSeeds_pumpkin
    for i in 0 ..< 3:
      if int32(level.getRandom().genrand_int32() mod 0xf'u32) <= a2:
        discard self.popResource(a0, a1, initItemInstance(seed))

proc getResource(self: StemBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stemblock_getResource".} =
  -1

proc getResourceCount(self: StemBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stemblock_getResourceCount".} =
  1

proc asItemInstance(self: StemBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "stemblock_asItemInstance".} =
  if self.fruit.isType(Block.mPumpkin):
    return initItemInstance(Item.mSeeds_pumpkin)
  if self.fruit.isType(Block.mMelon):
    return initItemInstance(Item.mSeeds_melon)
  initItemInstance()

proc onFertilized(self: StemBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "stemblock_onFertilized".} =
  let d = region.getData(pos)
  if d < BushBlock.MAX_GROWTH:
    self.growCrops(region, pos)
  d < BushBlock.MAX_GROWTH

proc canBeSilkTouched(self: StemBlock): bool {.impl: "stemblock_canBeSilkTouched".} =
  false

proc destruct(self: StemBlock) {.impl: "stemblock_destruct".} =
  Block_destruct(self)
