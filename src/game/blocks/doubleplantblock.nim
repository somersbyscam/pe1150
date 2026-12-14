import api
import game/blocks/blockstypes

proc construct(self: DoublePlantBlock, name: string, id: int32) {.impl: "doubleplantblock_construct".} =
  construct(BushBlock(self), name, id, Material.getMaterial(MaterialType(9)))
  self.unk27c = initAABB()
  self.renderLayer = BlockRenderLayer(6)
  self.unk27c.set(Vec3(x: 0.30000001192092896'f32, y: 0, z: 0.30000001192092896'f32), Vec3(x: 0.699999988079071'f32, y: 1'f32, z: 0.699999988079071'f32))
  self.setVisualShape(Vec3(x: 0.30000001192092896'f32, y: 0, z: 0.30000001192092896'f32), Vec3(x: 0.699999988079071'f32, y: 0.6000000238418579'f32, z: 0.699999988079071'f32))

proc getVariant(self: DoublePlantBlock, aux: int32): int32 {.impl: "doubleplantblock_getVariant".} =
  int32(stateValue(self, 0x18, uint8(aux and 0xff)))

proc getType(self: DoublePlantBlock, aux: int32): int32 {.impl: "doubleplantblock_getType".} =
  let v = stateValue(self, 0x18, uint8(aux and 0xff))
  if v < 6: int32(v) else: 2

proc getType(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "doubleplantblock_getTypeV2".} =
  var data = region.getData(pos)
  if stateBool(self, 0xb, data):
    data = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  let v = int32(stateValue(self, 0x18, data))
  if v < 6: v else: 2

proc isTop(self: DoublePlantBlock, aux: uint8): bool {.impl: "doubleplantblock_isTop".} =
  stateBool(self, 0xb, aux)

proc getOrientation(self: DoublePlantBlock, aux: int32): int32 {.impl: "doubleplantblock_getOrientation".} =
  int32(stateValue(self, 0xc, uint8(aux and 0xff)))

proc getOrientation(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "doubleplantblock_getOrientationV2".} =
  var data = region.getData(pos)
  if not stateBool(self, 0xb, data):
    data = region.getData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  int32(stateValue(self, 0xc, data))

proc mayPlace(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "doubleplantblock_mayPlace".} =
  if not Block_mayPlace(self, region, pos):
    return false
  region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))

proc mayPlace(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doubleplantblock_mayPlaceV2".} =
  self.mayPlace(region, pos, 0)

proc isCoveredByTopSnow(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doubleplantblock_isCoveredByTopSnow".} =
  if stateBool(self, 0xb, region.getData(pos)):
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mTopSnow.blockId.value:
      return true
  false

proc isTop(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doubleplantblock_isTopV2".} =
  stateBool(self, 0xb, region.getData(pos))

proc checkAlive(self: DoublePlantBlock, region: BlockSource, pos: BlockPos) {.impl: "doubleplantblock_checkAlive".} =
  if not self.canSurvive(region, pos):
    if stateBool(self, 0xb, region.getData(pos)):
      if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mTopSnow.blockId.value:
        return
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(region.getData(pos)) shl 8) or uint32(self.blockId.value)), nil)
    discard region.setBlockAndData(pos, FullBlock.AIR, 3, nil)

proc neighborChanged(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "doubleplantblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    let data = region.getData(pos)
    if not stateBool(self, 0xb, data) and pos.x == neighborPos.x and pos.y - 1 == neighborPos.y and pos.z == neighborPos.z:
      self.spawnResources(region, pos, int32(data), 1.0'f32, 0)
    if stateBool(self, 0xb, region.getData(pos)):
      if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mTopSnow.blockId.value:
        return
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(data) shl 8) or uint32(self.blockId.value)), nil)
    discard region.setBlockAndData(pos, FullBlock.AIR, 3, nil)

proc canSurvive(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doubleplantblock_canSurvive".} =
  var base: BlockPos
  if not stateBool(self, 0xb, region.getData(pos)):
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value != self.blockId.value:
      return false
    base = pos
  else:
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value != self.blockId.value:
      return false
    base = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  BushBlock_canSurvive(self, region, base)

proc getResource(self: DoublePlantBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "doubleplantblock_getResource".} =
  let v = stateValue(self, 0x18, uint8(aux and 0xff))
  if v == 3:
    return -1
  if v == 2:
    if (random.genrand_int32() and 7) == 0:
      return int32(Item.mSeeds_wheat.id)
    return -1
  int32(self.blockId.value)

proc getResourceCount(self: DoublePlantBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "doubleplantblock_getResourceCount".} =
  int32(random.genrand_int32() mod (cast[uint32](bonusLevel *% 2 +% 1)) + 1)

proc asItemInstance(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "doubleplantblock_asItemInstance".} =
  initItemInstance(self, 1, self.getType(region, pos))

proc getSpawnResourcesAuxValue(self: DoublePlantBlock, aux: uint8): uint8 {.impl: "doubleplantblock_getSpawnResourcesAuxValue".} =
  uint8(stateValue(self, 0x18, aux))

proc getColorForParticle(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "doubleplantblock_getColorForParticle".} =
  let v = stateValue(self, 0x18, uint8(aux and 0xff))
  if int32(v) < 6 and (uint8(v) or 1) != 3:
    return 0xffffff
  Block.mGrass.getColor(region, pos, uint8(aux and 0xff))

proc getColor(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: uint8): int32 {.impl: "doubleplantblock_getColor".} =
  if (uint8(self.getType(region, pos)) or 1) == 3:
    return Block.mGrass.getColor(region, pos, aux)
  0xffffff

proc placeAt(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: uint8, updateFlags: int32, entity: Entity) {.impl: "doubleplantblock_placeAt".} =
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: aux), updateFlags, entity)
  let st = self.getBlockState(BlockStateBlockStates(0xb))
  let upper = uint8(not st.getMask() and uint32(aux) and 0xff) or blockStateShift(st, 1)
  discard region.setBlockAndData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), FullBlock(id: self.blockId, data: upper), updateFlags, entity)

proc playerDestroy(self: DoublePlantBlock, player: Player, pos: BlockPos, aux: int32) {.impl: "doubleplantblock_playerDestroy".} =
  if not player.getLevel().isClientSide():
    let sel = player.getSelectedItem()
    if sel.valid and sel.item != nil and not sel[].isNull() and player.getSelectedItem().item == Item.mShears:
      if self.popGrassResources(player.getRegion(), pos, aux, player):
        return
  Block_playerDestroy(self, player, pos, aux)

proc popGrassResources(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: int32, player: Player): bool {.impl: "doubleplantblock_popGrassResources".} =
  let t = uint8(self.getType(region, pos))
  if (t or 1) == 3:
    discard self.popResource(region, pos, initItemInstance(Block.mTallgrass, 2, int32(t == 3) + 1))
    return true
  false

proc playerWillDestroy(self: DoublePlantBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "doubleplantblock_playerWillDestroy".} =
  let region = player.getRegion()
  if stateBool(self, 0xb, region.getData(pos)):
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value == Block.mTopSnow.blockId.value:
      discard region.setBlockAndData(pos, FullBlock.AIR, 3, nil)
      region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(aux and 0xff) shl 8) or uint32(self.blockId.value)), nil)
      return false
  Block_playerWillDestroy(self, player, pos, aux)

proc popFlowerResources(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, aux: int32, entity: Entity): bool {.impl: "doubleplantblock_popFlowerResources".} =
  discard self.popResource(region, pos, initItemInstance(Block.mDoublePlant, 1, self.getType(region, pos)))
  true

proc onPlace(self: DoublePlantBlock, region: BlockSource, pos: BlockPos) {.impl: "doubleplantblock_onPlace".} =
  let data = region.getData(pos)
  if not stateBool(self, 0xb, data):
    let st = self.getBlockState(BlockStateBlockStates(0xb))
    let upper = uint8(not st.getMask() and uint32(data) and 0xff) or uint8(blockStateShift(st, 1) and 0xff)
    discard region.setBlockAndData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), self.blockId, upper, 3, nil)

proc onLoaded(self: DoublePlantBlock, region: BlockSource, pos: BlockPos) {.impl: "doubleplantblock_onLoaded".} =
  let data = region.getData(pos)
  if stateBool(self, 0xb, data):
    let here = self.getType(region, pos)
    let below = self.getType(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
    if here != below:
      let st = self.getBlockState(BlockStateBlockStates(0x18))
      let d = uint8(not st.getMask() and uint32(data) and 0xff) or uint8((cast[uint32](below) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
      discard region.setBlockAndData(pos, self.blockId, d, 3, nil)

proc onFertilized(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "doubleplantblock_onFertilized".} =
  let t = uint32(self.getType(region, pos))
  let r = (t or 1) != 3
  if r:
    discard self.popFlowerResources(region, pos, 0, entity)
  r

proc buildDescriptionName(self: DoublePlantBlock, aux: uint8): string {.impl: "doubleplantblock_buildDescriptionName".} =
  const names = ["sunflower", "syringa", "grass", "fern", "rose", "paeonia"]
  let idx = if aux < 6: int(aux) else: 0
  I18n.get(self.descriptionId & "." & names[idx] & ".name")

proc getSecondPart(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "doubleplantblock_getSecondPart".} =
  let delta = if stateBool(self, 0xb, region.getData(pos)): -1'i32 else: 1'i32
  outPos = BlockPos(x: pos.x, y: pos.y + delta, z: pos.z)
  true

proc onGraphicsModeChanged(self: DoublePlantBlock, a0: bool, fancy: bool, a2: bool) {.impl: "doubleplantblock_onGraphicsModeChanged".} =
  Block_onGraphicsModeChanged(self, a0, fancy, a2)
  self.renderLayer = BlockRenderLayer(if fancy: 0 else: 6)

proc canBeBuiltOver(self: DoublePlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doubleplantblock_canBeBuiltOver".} =
  (self.getType(region, pos) or 1) == 3

proc canBeSilkTouched(self: DoublePlantBlock): bool {.impl: "doubleplantblock_canBeSilkTouched".} =
  false

proc randomlyModifyPosition(self: DoublePlantBlock, pos: BlockPos, seed: var int32): Vec3 {.impl: "doubleplantblock_randomlyModifyPosition".} =
  var v = initVec3(pos)
  let s = cast[uint32](pos.randomSeed())
  seed = cast[int32](s)
  v.x = v.x + -0.15'f32 + float32(int32((s shr 16) and 0xf)) * 0.020000001'f32
  v.z = -0.15'f32 + v.z + float32(int32((s shr 24) and 0xf)) * 0.020000001'f32
  v

proc randomlyModifyPosition(self: DoublePlantBlock, pos: BlockPos): Vec3 {.impl: "doubleplantblock_randomlyModifyPositionV2".} =
  var seed = 0'i32
  self.randomlyModifyPosition(pos, seed)

proc getAABB(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "doubleplantblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let shape = self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.set(shape.min, shape.max)
  bufferAABB.move(self.randomlyModifyPosition(pos))
  bufferAABB

proc getVisualShape(self: DoublePlantBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "doubleplantblock_getVisualShape".} =
  self.getVisualShape(region.getData(pos), bufferAABB, isClipping)

proc getVisualShape(self: DoublePlantBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "doubleplantblock_getVisualShapeV2".} =
  if not stateBool(self, 0xb, aux):
    bufferAABB.set(self.unk27c)
    return bufferAABB
  Block_getVisualShape(self, aux, bufferAABB, isClipping)

proc destruct(self: DoublePlantBlock) {.impl: "doubleplantblock_destruct".} =
  Block_destruct(self)
