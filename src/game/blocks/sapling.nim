import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: Sapling, name: string, id: int32) {.impl: "sapling_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(8)))
  Block_setVisualShape(self, Vec3(x: cast[float32](0x3dcccccc'u32), y: 0'f32, z: cast[float32](0x3dcccccc'u32)),
    Vec3(x: cast[float32](0x3f666666'u32), y: cast[float32](0x3f4ccccd'u32), z: cast[float32](0x3f666666'u32)))
  self.renderLayer = BlockRenderLayer(6)

proc getSpawnResourcesAuxValue(self: Sapling, aux: uint8): uint8 {.impl: "sapling_getSpawnResourcesAuxValue".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  uint8((stateGet(st, aux) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)

proc onFertilized(self: Sapling, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "sapling_onFertilized".} =
  let random = addr region.getLevel2().getRandom()
  if not entity.isNil and entity.isCreative():
    self.growTree(region, pos, random[], entity)
    return true
  let f = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
  if not (f >= 0.45'f32):
    self.advanceTree(region, pos, random[], entity)
  true

proc growTree(self: Sapling, region: BlockSource, pos: BlockPos, random: var Random, entity: Entity) {.impl: "sapling_growTree".} =
  if region.getLevel2().isClientSide():
    return
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  let raw = region.getData(pos)
  let st2 = self.getBlockState(BlockStateBlockStates(0x18))
  let data = uint8((stateGet(st, raw) shl ((st2.endBit + 1 - st2.numBits) and 0x1f)) and 0xff)
  var xo = 0'i32
  var zo = 0'i32
  var big = false
  var feature: Feature
  case data
  of 0:
    let r = random.genrand_int32()
    if r mod 10 != 0:
      let oak = OakFeature()
      construct(TreeFeature(oak), entity, 0, 0, false)
      feature = oak
    else:
      feature = newFancyTreeFeature(entity)
  of 1:
    feature = self.generateRedwoodTree(xo, zo, big, pos, region, entity)
    if not big:
      zo = 0
      xo = 0
      feature = newSpruceFeature(entity)
  of 2:
    feature = newBirchFeature(entity, false)
  of 3:
    feature = self.generateJungleTree(xo, zo, big, pos, region, entity)
    if not big:
      zo = 0
      xo = 0
      feature = newTreeFeature(entity, 3, 3, false)
  of 4:
    feature = newSavannaTreeFeature(entity)
  of 5:
    feature = self.generateRoofTree(xo, zo, big, pos, region, entity)
    if not big:
      return
  else:
    let oak = OakFeature()
    construct(TreeFeature(oak), entity, 0, 0, false)
    feature = oak
  if big:
    discard region.setBlockNoUpdate(pos.x + xo, pos.y, pos.z + zo, BlockID.AIR)
    discard region.setBlockNoUpdate(pos.x + 1 + xo, pos.y, pos.z + zo, BlockID.AIR)
    discard region.setBlockNoUpdate(pos.x + xo, pos.y, pos.z + 1 + zo, BlockID.AIR)
    discard region.setBlockNoUpdate(pos.x + 1 + xo, pos.y, pos.z + 1 + zo, BlockID.AIR)
  else:
    discard region.setBlockNoUpdate(pos.x, pos.y, pos.z, BlockID.AIR)
    zo = 0
    xo = 0
  if not feature.place(region, BlockPos(x: pos.x + xo, y: pos.y, z: pos.z + zo), random):
    let fb = FullBlock(id: self.blockId, data: data)
    if not big:
      discard region.setBlockAndDataNoUpdate(pos.x, pos.y, pos.z, fb)
    else:
      discard region.setBlockAndDataNoUpdate(pos.x + xo, pos.y, pos.z + zo, fb)
      discard region.setBlockAndDataNoUpdate(pos.x + 1 + xo, pos.y, pos.z + zo, fb)
      discard region.setBlockAndDataNoUpdate(pos.x + xo, pos.y, pos.z + 1 + zo, fb)
      discard region.setBlockAndDataNoUpdate(pos.x + 1 + xo, pos.y, pos.z + 1 + zo, fb)

proc advanceTree(self: Sapling, region: BlockSource, pos: BlockPos, random: var Random, entity: Entity) {.impl: "sapling_advanceTree".} =
  var d = region.getData(pos)
  let st = self.getBlockState(BlockStateBlockStates(0))
  if not st.getBool(d):
    d = cast[uint8]((not st.getMask() and uint32(d)) or (1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)))
    discard region.setBlockAndData(pos, self.blockId, d, 4, nil)
  else:
    self.growTree(region, pos, random, entity)

proc isSapling(self: Sapling, region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "sapling_isSapling".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  let d = region.getData(pos)
  let id = region.getBlockID(pos.x, pos.y, pos.z)
  int32(stateGet(st, d)) == a2 and id.value == self.blockId.value

proc findSaplingSquare(self: Sapling, a0: var int32, a1: var int32, pos: BlockPos, region: BlockSource, variant: int32): bool =
  a0 = 0
  while true:
    a1 = 0
    while true:
      if self.isSapling(region, BlockPos(x: a0 + pos.x, y: pos.y, z: a1 + pos.z), variant) and
          self.isSapling(region, BlockPos(x: a0 + 1 + pos.x, y: pos.y, z: pos.z + a1), variant) and
          self.isSapling(region, BlockPos(x: pos.x + a0, y: pos.y, z: a1 + 1 + pos.z), variant) and
          self.isSapling(region, BlockPos(x: a0 + 1 + pos.x, y: pos.y, z: a1 + 1 + pos.z), variant):
        return true
      a1 -= 1
      if not (-2 < a1):
        break
    a0 -= 1
    if a0 < -1:
      return false

proc generateRedwoodTree(self: Sapling, a0: var int32, a1: var int32, a2: var bool, pos: BlockPos, region: BlockSource, entity: Entity): Feature {.impl: "sapling_generateRedwoodTree".} =
  if self.findSaplingSquare(a0, a1, pos, region, 1):
    a2 = true
    return newMegaPineTreeFeature(entity, true)
  nil

proc generateJungleTree(self: Sapling, a0: var int32, a1: var int32, a2: var bool, pos: BlockPos, region: BlockSource, entity: Entity): Feature {.impl: "sapling_generateJungleTree".} =
  if self.findSaplingSquare(a0, a1, pos, region, 3):
    a2 = true
    return newMegaJungleTreeFeature(entity, 10, 0x14, 3, 3)
  nil

proc generateRoofTree(self: Sapling, a0: var int32, a1: var int32, a2: var bool, pos: BlockPos, region: BlockSource, entity: Entity): Feature {.impl: "sapling_generateRoofTree".} =
  if self.findSaplingSquare(a0, a1, pos, region, 5):
    a2 = true
    return newRoofTreeFeature(entity)
  nil

proc getVariant(self: Sapling, a0: int32): int32 {.impl: "sapling_getVariant".} =
  int32(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff))

proc tick(self: Sapling, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "sapling_tick".} =
  if a0.getLevel2().isClientSide():
    return
  BushBlock_tick(self, a0, a1, a2)
  let light = a0.getRawBrightness(BlockPos(x: a1.x, y: a1.y + 1, z: a1.z), true).value
  if int32(light) >= int32(Brightness.MAX.value) - 6:
    if a2.genrand_int32() mod 7'u32 == 0:
      self.advanceTree(a0, a1, a2, nil)

proc buildDescriptionName(self: Sapling, aux: uint8): string {.impl: "sapling_buildDescriptionName".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  let idx = if v < 6: int(v) else: 0
  let names = ["oak", "spruce", "birch", "jungle", "acacia", "big_oak"]
  var s = self.descriptionId
  s.add "."
  s.add names[idx]
  s.add ".name"
  I18n.get(s)

proc destruct(self: Sapling) {.impl: "sapling_destruct".} =
  Block_destruct(self)
