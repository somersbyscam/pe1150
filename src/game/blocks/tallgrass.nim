import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: TallGrass, name: string, id: int32) {.impl: "tallgrass_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(9)))
  Block_setVisualShape(self, Vec3(x: cast[float32](0x3dcccccc'u32), y: 0'f32, z: cast[float32](0x3dcccccc'u32)),
    Vec3(x: cast[float32](0x3f666666'u32), y: cast[float32](0x3f4ccccd'u32), z: cast[float32](0x3f666666'u32)))
  self.canBuildOver = true
  self.renderLayer = BlockRenderLayer(6)

proc getColor(self: TallGrass, a0: int32): int32 {.impl: "tallgrass_getColor".} =
  Block.mGrass.getColor(a0)

proc getColor(self: TallGrass, a0: BlockSource, a1: BlockPos, a2: uint8): int32 {.impl: "tallgrass_getColorV2".} =
  Block.mGrass.getColor(a0, a1, a2)

proc getMapColor(self: TallGrass, region: BlockSource, pos: BlockPos): Color {.impl: "tallgrass_getMapColor".} =
  Block.mGrass.getMapColor(region, pos)

proc getResource(self: TallGrass, a0: var Random, a1: int32, a2: int32): int32 {.impl: "tallgrass_getResource".} =
  if (a0.genrand_int32() and 7'u32) == 0:
    return int32(Item.mSeeds_wheat.id)
  -1

proc playerDestroy(self: TallGrass, a0: Player, a1: BlockPos, a2: int32) {.impl: "tallgrass_playerDestroy".} =
  if not a0.getLevel().isClientSide():
    let sel = a0.getSelectedItem()
    if sel[].valid and not sel[].item.isNil and not sel[].isNull() and sel[].item == Item.mShears:
      discard self.popResource(a0.getRegion(), a1, initItemInstance(Block.mTallgrass, 1, a2))
      return
  Block_playerDestroy(self, a0, a1, a2)

proc buildDescriptionName(self: TallGrass, aux: uint8): string {.impl: "tallgrass_buildDescriptionName".} =
  var s = self.descriptionId
  if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux) == 1:
    s.add ".grass.name"
  else:
    s.add ".fern.name"
  I18n.get(s)

proc randomlyModifyPosition(self: TallGrass, pos: BlockPos): Vec3 {.impl: "tallgrass_randomlyModifyPosition".} =
  var v = initVec3(pos)
  let seed = uint32(pos.randomSeed())
  v.x = v.x + -0.175'f32 + float32(seed shr 16 and 0xf) * 0.023333333'f32
  v.y = v.y + -0.35'f32 + float32(seed shr 20 and 0xf) * 0.023333333'f32
  v.z = float32(seed shr 24 and 0xf) * 0.023333333'f32 + -0.175'f32 + v.z
  v

proc getAABB(self: TallGrass, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "tallgrass_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let shape = self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.set(shape.min, shape.max)
  bufferAABB.move(self.randomlyModifyPosition(pos))
  bufferAABB

proc canSurvive(self: TallGrass, a0: BlockSource, a1: BlockPos): bool {.impl: "tallgrass_canSurvive".} =
  self.mayPlaceOn(a0.getBlock(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)))

proc onFertilized(self: TallGrass, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "tallgrass_onFertilized".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), region.getData(pos))
  if not region.getMaterial(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).isType(MaterialType(0)):
    return false
  if not BushBlock_canSurvive(self, region, pos):
    return false
  DoublePlantBlock(Block.mDoublePlant).placeAt(region, pos, uint8((v and 1'u32) xor 3'u32), 3, entity)
  true

proc mayConsumeFertilizer(self: TallGrass, region: BlockSource): bool {.impl: "tallgrass_mayConsumeFertilizer".} =
  let u = region.getLevel2().getRandom().genrand_int32()
  u == ((u div 5'u32) and 0x3ffffffe'u32) * 5'u32

proc onGraphicsModeChanged(self: TallGrass, a0: bool, a1: bool, a2: bool) {.impl: "tallgrass_onGraphicsModeChanged".} =
  Block_onGraphicsModeChanged(self, a0, a1, a2)
  self.renderLayer = BlockRenderLayer(if a1: 0 else: 6)

proc canBeSilkTouched(self: TallGrass): bool {.impl: "tallgrass_canBeSilkTouched".} =
  false

proc destruct(self: TallGrass) {.impl: "tallgrass_destruct".} =
  Block_destruct(self)
