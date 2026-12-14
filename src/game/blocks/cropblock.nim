import api
import game/blocks/blockstypes

proc construct(self: CropBlock, name: string, id: int32) {.impl: "cropblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setTicking(self, true)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.25'f32, z: 1'f32))
  self.renderLayer = BlockRenderLayer(6)

proc tick(self: CropBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "cropblock_tick".} =
  BushBlock_tick(self, region, pos, random)
  let light = region.getRawBrightness(pos, true).value
  if int32(Brightness.MAX.value) - 6 <= int32(light):
    let age = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), region.getData(pos)))
    if age < int32(BushBlock.MAX_GROWTH):
      let n = cast[uint32](ftoi(25'f32 / self.getGrowthSpeed(region, pos)))
      if n != 0:
        if random.genrand_int32() mod n != 0:
          return
      discard region.setBlockAndData(pos.x, pos.y, pos.z, self.blockId, uint8(age + 1), 3)

proc getGrowthSpeed(self: CropBlock, region: BlockSource, pos: BlockPos): float32 {.impl: "cropblock_getGrowthSpeed".} =
  let n = region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value
  let s = region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value
  let w = region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value
  let e = region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value
  let nw = region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z - 1)).value
  let ne = region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z - 1)).value
  let se = region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z + 1)).value
  let sw = region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z + 1)).value
  let me = self.blockId.value
  let diagonal = nw == me or ne == me or se == me or sw == me
  var speed = 1'f32
  for xx in pos.x - 1 .. pos.x + 1:
    for zz in pos.z - 1 .. pos.z + 1:
      var g = 0'f32
      if region.getBlockID(xx, pos.y - 1, zz).value == Block.mFarmland.blockId.value:
        let moisture = blockStateValue(Block.mFarmland.getBlockState(BlockStateBlockStates(0x16)), region.getData(xx, pos.y - 1, zz))
        g = if moisture != 0: 3'f32 else: 1'f32
      var adj = g
      if zz != pos.z:
        adj = g * 0.25'f32
      if xx != pos.x:
        adj = g * 0.25'f32
      speed = speed + adj
  if diagonal or ((w == me or e == me) and (n == me or s == me)):
    speed = speed * 0.5'f32
  speed

proc canSurvive(self: CropBlock, region: BlockSource, pos: BlockPos): bool {.impl: "cropblock_canSurvive".} =
  if region.getRawBrightness(pos, true).value < 8 and not region.canSeeSky(pos):
    return false
  self.mayPlaceOn(region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)))

proc getVariant(self: CropBlock, aux: int32): int32 {.impl: "cropblock_getVariant".} =
  min(uint32(aux and 0xff), uint32(BushBlock.MAX_GROWTH)).int32

proc spawnResources(self: CropBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "cropblock_spawnResources".} =
  Block_spawnResources(self, region, pos, aux, chance, 0)
  let level = region.getLevel2()
  if not level.isClientSide():
    let age = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), uint8(aux and 0xff)))
    if int32(BushBlock.MAX_GROWTH) <= age and -3 < bonusLevel:
      var i = -1'i32
      while true:
        if int32(level.getRandom().genrand_int32() mod 15) <= age:
          discard self.popResource(region, pos, initItemInstance(self.getBaseSeed(), 1, 0))
        inc i
        if not (i < bonusLevel + 2):
          break

proc getResource(self: CropBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "cropblock_getResource".} =
  let age = blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), uint8(aux and 0xff))
  if age == uint32(BushBlock.MAX_GROWTH):
    self.getBasePlantId()
  else:
    int32(self.getBaseSeed().id)
proc getResourceCount(self: CropBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "cropblock_getResourceCount".} =
  1

proc asItemInstance(self: CropBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "cropblock_asItemInstance".} =
  initItemInstance(self.getBaseSeed())

proc mayPlaceOn(self: CropBlock, other: Block): bool {.impl: "cropblock_mayPlaceOn".} =
  other.isType(Block.mFarmland)

proc getBaseSeed(self: CropBlock): Item {.impl: "cropblock_getBaseSeed".} =
  Item.mSeeds_wheat

proc getBasePlantId(self: CropBlock): int32 {.impl: "cropblock_getBasePlantId".} =
  int32(Item.mWheat.id)

proc getAABB(self: CropBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "cropblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let age = min(blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), region.getData(pos)), uint32(BushBlock.MAX_GROWTH))
  bufferAABB.set(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: float32((age and 0xff) + 1) * 0.1428571492433548'f32, z: 1'f32))
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc isCropBlock(self: CropBlock): bool {.impl: "cropblock_isCropBlock".} =
  true

proc onFertilized(self: CropBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "cropblock_onFertilized".} =
  if entity == nil or not entity.isCreative():
    let age = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), region.getData(pos)))
    if int32(BushBlock.MAX_GROWTH) <= age:
      return false
    BushBlock(self).growCrops(region, pos)
  else:
    let st = self.getBlockState(BlockStateBlockStates(0x11))
    discard st.getMask()
    discard region.setBlockAndData(pos.x, pos.y, pos.z, self.blockId, uint8((uint32(BushBlock.MAX_GROWTH) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff), 3)
  true

proc canBeSilkTouched(self: CropBlock): bool {.impl: "cropblock_canBeSilkTouched".} =
  false

proc destruct(self: CropBlock) {.impl: "cropblock_destruct".} =
  Block_destruct(self)
