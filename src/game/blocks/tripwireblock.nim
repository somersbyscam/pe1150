import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: TripWireBlock, name: string, id: int32) {.impl: "tripwireblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xf)))
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.15625'f32, z: 1'f32))
  self.setTicking(true)
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getTickDelay(self: TripWireBlock): int32 {.impl: "tripwireblock_getTickDelay".} =
  0xa

proc getAABB(self: TripWireBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "tripwireblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  discard self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getVisualShape(self: TripWireBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "tripwireblock_getVisualShape".} =
  let attached = self.getBlockState(BlockStateBlockStates(2)).getBool(aux)
  var lo = Vec3.ZERO
  var hi: Vec3
  if not self.getBlockState(BlockStateBlockStates(0x23)).getBool(aux):
    hi = Vec3(x: 1'f32, y: 0.09375'f32, z: 1'f32)
  elif attached:
    lo = Vec3(x: 0'f32, y: 0.0625'f32, z: 0'f32)
    hi = Vec3(x: 1'f32, y: 0.15625'f32, z: 1'f32)
  else:
    hi = Vec3(x: 1'f32, y: 0.5'f32, z: 1'f32)
  bufferAABB.set(lo, hi)
  bufferAABB

proc isAttached(self: TripWireBlock, a0: uint8): bool {.impl: "tripwireblock_isAttached".} =
  self.getBlockState(BlockStateBlockStates(2)).getBool(a0)

proc isSuspended(self: TripWireBlock, a0: uint8): bool {.impl: "tripwireblock_isSuspended".} =
  self.getBlockState(BlockStateBlockStates(0x23)).getBool(a0)

proc getVisualShape(self: TripWireBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "tripwireblock_getVisualShapeV2".} =
  self.getVisualShape(region.getData(pos), bufferAABB, isClipping)

proc onPlace(self: TripWireBlock, a0: BlockSource, a1: BlockPos) {.impl: "tripwireblock_onPlace".} =
  let st = self.getBlockState(BlockStateBlockStates(0x23))
  let v = 1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)
  let fb = a0.getBlockAndData(a1)
  discard a0.setBlockAndData(a1, FullBlock(id: fb.id, data: uint8(v and 0xff)), 3, nil)
  self.updateSource(a0, a1, int32(v and 0xff))

proc updateSource(self: TripWireBlock, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "tripwireblock_updateSource".} =
  let hook = Block.mTripwireHook
  for dir in 0 .. 1:
    let sx = Direction.STEP_X[dir]
    let sz = Direction.STEP_Z[dir]
    var i = 1'i32
    while i < 0x2a:
      let p = BlockPos(x: pos.x + sx * i, y: pos.y, z: pos.z + sz * i)
      let blk = region.getBlock(p)
      if blk.isType(hook):
        if stateGet(hook.getBlockState(BlockStateBlockStates(0xc)), region.getData(p)) == uint32(uint8(Direction.DIRECTION_OPPOSITE[dir])):
          TripWireHookBlock(hook).calculateState(region, p, false, int32(region.getData(p)), true, i, a2)
        break
      if not blk.isType(Block.mTripwire):
        break
      inc i

proc onRemove(self: TripWireBlock, a0: BlockSource, a1: BlockPos) {.impl: "tripwireblock_onRemove".} =
  Block_onRemove(self, a0, a1)

proc playerWillDestroy(self: TripWireBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "tripwireblock_playerWillDestroy".} =
  let region = player.getRegion()
  let sel = player.getSelectedItem()
  let sheared = sel[].valid and not sel[].item.isNil and not sel[].isNull() and sel[].item == Item.mShears
  let st = self.getBlockState(BlockStateBlockStates(0x1e))
  var v = not st.getMask() and uint32(aux)
  if not sheared:
    v = v or (1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f))
  self.updateSource(region, pos, int32(v and 0xff))
  Block_playerWillDestroy(self, player, pos, aux)

proc getResource(self: TripWireBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "tripwireblock_getResource".} =
  int32(Item.mString.id)

proc asItemInstance(self: TripWireBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "tripwireblock_asItemInstance".} =
  initItemInstance(Item.mString)

proc getSilkTouchItemInstance(self: TripWireBlock, a0: uint8): ItemInstance {.impl: "tripwireblock_getSilkTouchItemInstance".} =
  initItemInstance(Item.mString)

proc entityInside(self: TripWireBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "tripwireblock_entityInside".} =
  if not a0.getLevel2().isClientSide():
    if not self.getBlockState(BlockStateBlockStates(0x1e)).getBool(a0.getData(a1)):
      self.checkPressed(a0, a1)

proc isPowered(self: TripWireBlock, a0: uint8): bool {.impl: "tripwireblock_isPowered".} =
  self.getBlockState(BlockStateBlockStates(0x1e)).getBool(a0)

proc checkPressed(self: TripWireBlock, region: BlockSource, pos: BlockPos) {.impl: "tripwireblock_checkPressed".} =
  let fb = region.getBlockAndData(pos)
  var data = fb.data
  let powered = self.getBlockState(BlockStateBlockStates(0x1e)).getBool(data)
  var tmp = initAABB()
  let s = self.getVisualShape(data, tmp, false)
  let box = initAABB(s.min.x + float32(pos.x), s.min.y + float32(pos.y), s.min.z + float32(pos.z),
    s.max.x + float32(pos.x), s.max.y + float32(pos.y), s.max.z + float32(pos.z))
  let pressed = region.getEntities(nil, box)[].len != 0
  if pressed and not powered:
    let st = self.getBlockState(BlockStateBlockStates(0x1e))
    data = uint8(not st.getMask() and 0xff) and data or uint8((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
  if not pressed and powered:
    data = uint8(not self.getBlockState(BlockStateBlockStates(0x1e)).getMask() and 0xff) and data
  if powered != pressed:
    discard region.setBlockAndData(pos, FullBlock(id: fb.id, data: data), 3, nil)
    self.updateSource(region, pos, int32(data))
  if pressed:
    region.getTickQueue(pos)[].add(region, pos, self.blockId, 10, 0)

proc tick(self: TripWireBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "tripwireblock_tick".} =
  if not a0.getLevel2().isClientSide():
    if self.getBlockState(BlockStateBlockStates(0x1e)).getBool(a0.getData(a1)):
      self.checkPressed(a0, a1)

proc shouldConnectTo(T: typedesc[TripWireBlock], region: BlockSource, pos: BlockPos, a2: int32, a3: int32): bool {.impl: "tripwireblock_shouldConnectTo".} =
  let p = BlockPos(x: Direction.STEP_X[a3] + pos.x, y: pos.y, z: Direction.STEP_Z[a3] + pos.z)
  let blk = region.getBlock(p)
  if not blk.isType(Block.mTripwireHook):
    return blk.isType(Block.mTripwire)
  stateGet(Block.mTripwireHook.getBlockState(BlockStateBlockStates(0xc)), region.getData(p)) == uint32(uint8(Direction.DIRECTION_OPPOSITE[a3]))

proc isDisarmed(self: TripWireBlock, a0: uint8): bool {.impl: "tripwireblock_isDisarmed".} =
  self.getBlockState(BlockStateBlockStates(9)).getBool(a0)

proc destruct(self: TripWireBlock) {.impl: "tripwireblock_destruct".} =
  Block_destruct(self)
