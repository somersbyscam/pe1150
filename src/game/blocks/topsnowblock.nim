import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

func truncI(f: float32): int32 =
  if f >= -2147483648.0'f32 and f < 2147483648.0'f32: ftoi(f) else: low(int32)

proc registerRecoverableBlock(T: typedesc[TopSnowBlock], blockId: BlockID) {.impl: "topsnowblock_registerRecoverableBlock".} =
  TopSnowBlock.mRecoverableLookupSet.incl(int32(blockId.value))

proc checkIsRecoverableBlock(T: typedesc[TopSnowBlock], blockId: BlockID): bool {.impl: "topsnowblock_checkIsRecoverableBlock".} =
  int32(blockId.value) in TopSnowBlock.mRecoverableLookupSet

proc dataIDToRecoverableFullBlock(T: typedesc[TopSnowBlock], region: BlockSource, pos: BlockPos, a2: uint8): FullBlock {.impl: "topsnowblock_dataIDToRecoverableFullBlock".} =
  if Block.mTopSnow.getBlockState(BlockStateBlockStates(7)).getBool(a2):
    let extra = region.getExtraData(pos)
    if extra != 0:
      return FullBlock(id: BlockID(value: uint8(extra and 0xff)), data: uint8(extra shr 8))
  FullBlock(id: BlockID(value: 0), data: 0)

proc dataIDToHeight(T: typedesc[TopSnowBlock], a0: uint8): int32 {.impl: "topsnowblock_dataIDToHeight".} =
  int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a0)) + 1

proc getHeight(T: typedesc[TopSnowBlock], a0: uint8): uint32 {.impl: "topsnowblock_getHeight".} =
  stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a0)

proc buildData(T: typedesc[TopSnowBlock], region: BlockSource, pos: BlockPos, a2: int32, a3: bool): uint32 {.impl: "topsnowblock_buildData".} =
  let fb = region.getBlockAndData(pos)
  let snow = Block.mTopSnow
  let hs = snow.getBlockState(BlockStateBlockStates(0x13))
  var r: uint32
  if fb.id.value == snow.blockId.value:
    let d = region.getData(pos)
    var h: int32
    if a3:
      let sum = int32(stateGet(hs, d)) + a2
      h = if sum < 8: sum else: 7
    else:
      h = a2 - 1
    r = (not hs.getMask() and uint32(d) and 0xff'u32) or (uint32(h) shl ((hs.endBit + 1 - hs.numBits) and 0x1f))
  else:
    r = uint32(a2 - 1) shl ((hs.endBit + 1 - hs.numBits) and 0x1f)
    let id = fb.id.value
    if id != Block.mAir.blockId.value and int32(id) in TopSnowBlock.mRecoverableLookupSet:
      discard region.setExtraData(pos, uint16(fb.id.value) or (uint16(fb.data) shl 8))
      let cs = snow.getBlockState(BlockStateBlockStates(7))
      r = (not cs.getMask() and r) or (1'u32 shl ((cs.endBit + 1 - cs.numBits) and 0x1f))
  r and 0xff

proc construct(self: TopSnowBlock, name: string, id: int32) {.impl: "topsnowblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(0x14)))
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.125'f32, z: 1'f32))
  self.setTicking(true)
  self.canBuildOver = true
  self.unk24 = 0.45'f32
  self.setSolid(false)
  self.properties = BlockProperty(0x2001008)
  self.thickness = 0.13'f32
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32
  self.unk61 = false

proc checkIsPathable(self: TopSnowBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "topsnowblock_checkIsPathable".} =
  let region = entity.getRegion()
  let h = int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), region.getData(pathPos))) + 1
  if h == 8:
    return false
  let dy = pathPos.y - lastPathPos.y
  if dy <= 0:
    return true
  if dy > 1:
    return false
  if h < 4:
    return true
  let blk = region.getBlock(lastPathPos)
  var box = initAABB()
  if not blk.getCollisionShape(box, entity.getRegion(), lastPathPos, entity):
    return false
  not ((float32(h) * 0.125'f32 + float32(pathPos.y)) - box.max.y > 1'f32)

proc getVisualShape(self: TopSnowBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "topsnowblock_getVisualShape".} =
  self.getVisualShape(region.getData(pos), bufferAABB, isClipping)

proc getVisualShape(self: TopSnowBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "topsnowblock_getVisualShapeV2".} =
  let h = float32(int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), aux)) + 1) * 0.125'f32
  bufferAABB.set(Vec3.ZERO, Vec3(x: 1'f32, y: h, z: 1'f32))
  bufferAABB

proc getAABB(self: TopSnowBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "topsnowblock_getAABB".} =
  let h = int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), region.getData(pos))) + 1
  bufferAABB.set(float32(pos.x), float32(pos.y), float32(pos.z), float32(pos.x) + 1'f32, float32(h) * 0.125'f32 + float32(pos.y), 1'f32 + float32(pos.z))
  bufferAABB

proc getCollisionShape(self: TopSnowBlock, a0: var AABB, a1: BlockSource, a2: BlockPos, a3: Entity): bool {.impl: "topsnowblock_getCollisionShape".} =
  let v = int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a1.getData(a2)))
  let h = v + 1
  var top = 0'f32
  if h >= 4:
    top = 4'f32
  if not a3.isNil:
    let t = a3.getEntityTypeId()
    if t == 0x1312 or t == 0x131c:
      if v == 0:
        top = 1'f32
      else:
        top = float32(h) + -1'f32
    elif t == 0x40 or t == 0x400050:
      top = float32(h)
  a0.set(float32(a2.x), float32(a2.y), float32(a2.z), float32(a2.x) + 1'f32, top * 0.125'f32 + float32(a2.y), 1'f32 + float32(a2.z))
  true

proc onPlace(self: TopSnowBlock, a0: BlockSource, a1: BlockPos) {.impl: "topsnowblock_onPlace".} =
  discard

proc mayPlace(self: TopSnowBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "topsnowblock_mayPlace".} =
  let belowPos = BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)
  let below = a0.getBlock(belowPos)
  let at = a0.getBlock(a1)
  if not at.isType(Block.mAir) and not at.isSolid():
    let id = at.blockId.value
    if int32(id) notin TopSnowBlock.mRecoverableLookupSet and id != self.blockId.value:
      return false
  if below.isType(Block.mTopSnow):
    let d = a0.getData(belowPos)
    if stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), d) == 7:
      return true
  let mat = below.material
  if mat.isType(MaterialType(0x12)):
    return false
  if mat.isType(MaterialType(7)):
    return true
  a0.canProvideSupport(belowPos, 1, BlockSupportType(2))

proc tryToPlace(self: TopSnowBlock, a0: BlockSource, a1: BlockPos, a2: uint8): bool {.impl: "topsnowblock_tryToPlace".} =
  let fb = a0.getBlockAndData(a1)
  if not self.mayPlace(a0, a1):
    return Block_tryToPlace(self, a0, a1, a2)
  var p = a1
  var n: int32
  if fb.id.value == 0 or fb.id.value == self.blockId.value:
    n = int32(a2) + 1
  else:
    n = int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a2)) + 1
  while true:
    let d = TopSnowBlock.buildData(a0, p, 1, true)
    discard a0.setBlockAndData(p, FullBlock(id: self.blockId, data: uint8(d and 0xff)), 3, nil)
    if uint8(d and 0xff) == 7:
      inc p.y
    dec n
    if n == 0:
      break
  true

proc getPlacementDataValue(self: TopSnowBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "topsnowblock_getPlacementDataValue".} =
  int32(TopSnowBlock.buildData(a0.getRegion(), a1, 1, true) and 0xff)

proc neighborChanged(self: TopSnowBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "topsnowblock_neighborChanged".} =
  if a2.y < a1.y and a1.x == a2.x and a1.z == a2.z:
    HeavyBlock_neighborChanged(self, a0, a1, a2)

proc playerDestroy(self: TopSnowBlock, a0: Player, a1: BlockPos, a2: int32) {.impl: "topsnowblock_playerDestroy".} =
  if not a0.getLevel().isClientSide():
    let n = self.getResourceCount(a0.random, a2, 0)
    var i = 0'i32
    while i < n:
      discard self.popResource(a0.getRegion(), a1, initItemInstance(int32(Item.mSnowBall.id), 1, 0))
      inc i
    discard a0.getRegion().setBlock(a1.x, a1.y, a1.z, BlockID(value: 0), 3)

proc playerWillDestroy(self: TopSnowBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "topsnowblock_playerWillDestroy".} =
  let region = player.getRegion()
  var fb = FullBlock(id: BlockID(value: 0), data: 0)
  if Block.mTopSnow.getBlockState(BlockStateBlockStates(7)).getBool(uint8(aux and 0xff)):
    let extra = region.getExtraData(pos)
    if extra != 0:
      fb = FullBlock(id: BlockID(value: uint8(extra and 0xff)), data: uint8(extra shr 8))
  discard region.setBlockAndData(pos, fb, 3, player)
  true

proc onRemove(self: TopSnowBlock, a0: BlockSource, a1: BlockPos) {.impl: "topsnowblock_onRemove".} =
  Block_onRemove(self, a0, a1)
  discard a0.setExtraData(a1, 0)

proc getResource(self: TopSnowBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "topsnowblock_getResource".} =
  int32(Item.mSnowBall.id)

proc getResourceCount(self: TopSnowBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "topsnowblock_getResourceCount".} =
  let n = (int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a1 and 0xff)) + 1) shr 1
  if n == 0: 1 else: n

proc asItemInstance(self: TopSnowBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "topsnowblock_asItemInstance".} =
  initItemInstance(Block.mTopSnow)

proc tick(self: TopSnowBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "topsnowblock_tick".} =
  if a0.getBlockID(BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)).hasProperty(BlockProperty(0x2008)):
    return
  let level = a0.getLevel2()
  var melt = 0'i32
  if level.getGameRules().getBool(GameRules.DO_WEATHER_CYCLE):
    if (level.getRandom().genrand_int32() and 0xf) == 0:
      let weather = a0.getDimension2().getWeather()
      let biome = a0.getBiome(a1)

      if not weather.isSnowingAt(a0, a1) or biome.getTemperature() > Biome.RAIN_TEMP_THRESHOLD:
        let depth = truncI(biome.minSnowLevel * 8'f32)
        melt = 1
        if depth > 0:
          melt = int32(weather.calcSnowBlockDepth(a0, a1, depth + 1) > depth)
  let light = int32(a0.getBrightnessPair(a1).blk.value)
  if light >= 0xc:
    let v = light - 0xb
    let c = if v <= 8: v else: 8'i32
    if melt < c:
      melt = c
  if melt > 0:
    let data = a0.getData(a1)
    if melt > int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), data)):
      var fb = FullBlock(id: BlockID.AIR, data: 0)
      if Block.mTopSnow.getBlockState(BlockStateBlockStates(7)).getBool(data):
        let extra = a0.getExtraData(a1)
        if extra != 0:
          fb = FullBlock(id: BlockID(value: uint8(extra and 0xff)), data: uint8(extra shr 8))
      discard a0.setBlockAndData(a1.x, a1.y, a1.z, fb, 3)
      return
    let d = TopSnowBlock.buildData(a0, a1, -melt, true)
    discard a0.setBlockAndData(a1.x, a1.y, a1.z, Block.mTopSnow.blockId, uint8(d and 0xff), 2)
  if a0.getBlockID(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)).value == 0:
    HeavyBlock_tick(self, a0, a1, a2)

proc shouldRenderFace(self: TopSnowBlock, a0: BlockSource, a1: BlockPos, a2: int8, a3: AABB): bool {.impl: "topsnowblock_shouldRenderFace".} =
  if a2 == 1:
    return true
  if a0.getMaterial(a1) == self.material:
    return false
  Block_shouldRenderFace(self, a0, a1, a2, a3)

proc calcGroundFriction(self: TopSnowBlock, a0: Mob, a1: BlockPos): float32 {.impl: "topsnowblock_calcGroundFriction".} =
  0.6'f32

proc calcSnowThickness(self: TopSnowBlock, mob: Mob, pos: BlockPos): float32 {.impl: "topsnowblock_calcSnowThickness".} =
  let region = mob.getRegion()
  let v = int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), region.getData(pos)))
  if v < 7:
    if region.getBlockID(pos.x, pos.y - 1, pos.z).hasProperty(BlockProperty(0x2008)):
      return 1'f32
    let h = v + 1
    if h > 1:
      return float32(h) * 0.125'f32
    return 0'f32
  1'f32

proc canBeBuiltOver(self: TopSnowBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "topsnowblock_canBeBuiltOver".} =
  int32(stateGet(Block.mTopSnow.getBlockState(BlockStateBlockStates(0x13)), a0.getData(a1))) + 1 < 8

proc canHaveExtraData(self: TopSnowBlock): bool {.impl: "topsnowblock_canHaveExtraData".} =
  true

proc getDustColor(self: TopSnowBlock, aux: uint8): Color {.impl: "topsnowblock_getDustColor".} =
  Color.WHITE

proc shouldStopFalling(self: TopSnowBlock, a0: Entity): bool {.impl: "topsnowblock_shouldStopFalling".} =
  a0.onGround

proc canBeSilkTouched(self: TopSnowBlock): bool {.impl: "topsnowblock_canBeSilkTouched".} =
  false

proc isFree(self: TopSnowBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "topsnowblock_isFree".} =
  if HeavyBlock_isFree(self, a0, a1):
    return true
  let blk = Block.mBlocks[a0.getBlockID(a1).value]
  if blk.isNil:
    return true
  blk.material.isType(MaterialType(7))

proc startFalling(self: TopSnowBlock, a0: BlockSource, a1: BlockPos, a2: Block, a3: bool) {.impl: "topsnowblock_startFalling".} =
  let fb = a0.getBlockAndData(a1)
  var id = 0'u8
  var data = 0'u8
  if Block.mTopSnow.getBlockState(BlockStateBlockStates(7)).getBool(fb.data):
    let extra = a0.getExtraData(a1)
    if extra != 0:
      id = uint8(extra and 0xff)
      data = uint8(extra shr 8)
  if FullBlock(id: BlockID(value: id), data: data) != FullBlock.AIR:
    let mask = uint8(self.getBlockState(BlockStateBlockStates(7)).getMask() and 0xff)
    discard a0.setBlockAndData(a1, FullBlock(id: fb.id, data: not mask and fb.data), 2, nil)
    Block.mBlocks[id].spawnResources(a0, a1, int32(data), 1'f32, 0)
  HeavyBlock_startFalling(self, a0, a1, a2, a3)

proc isCovering(self: TopSnowBlock, a0: uint8): bool {.impl: "topsnowblock_isCovering".} =
  self.getBlockState(BlockStateBlockStates(7)).getBool(a0)

proc destruct(self: TopSnowBlock) {.impl: "topsnowblock_destruct".} =
  Block_destruct(self)

proc waterSpreadCausesSpawn(self: TopSnowBlock): bool {.impl: "topsnowblock_waterSpreadCausesSpawn".} =
  false
