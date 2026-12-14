import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if not region.isNil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

proc construct(self: RepeaterBlock, name: string, id: int32, a2: bool) {.impl: "repeaterblock_construct".} =
  construct(DiodeBlock(self), name, id, a2)
  self.properties = BlockProperty(0x2000000)
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.125'f32, z: 1'f32))
  self.renderLayer = BlockRenderLayer(9)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc updateDelay(self: RepeaterBlock, region: BlockSource, pos: BlockPos, a2: bool) {.impl: "repeaterblock_updateDelay".} =
  var fb = region.getBlockAndData(pos)
  var delay = stateGet(self.getBlockState(BlockStateBlockStates(0x22)), fb.data)
  if a2:
    delay = (delay + 1) - ((delay + 1) and 0xfffffffc'u32)
    let st = self.getBlockState(BlockStateBlockStates(0x22))
    fb.data = uint8(not st.getMask() and 0xff) and fb.data or uint8((delay shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    var c = system.sceneGraph.getComponent(pos, 0x4d435252'u64)
    if c.isNil:
      c = system.sceneGraph.getFromPendingAdd(pos, 0x4d435252'u64)
    if not c.isNil:
      RepeaterCapacitor(c).setDelay(int32(delay))
  discard region.setBlockAndData(pos, fb, 3, nil)

proc use(self: RepeaterBlock, player: Player, pos: BlockPos): bool {.impl: "repeaterblock_use".} =
  self.updateDelay(player.getRegion(), pos, true)
  true

proc getResource(self: RepeaterBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "repeaterblock_getResource".} =
  int32(Item.mRepeater.id)

proc asItemInstance(self: RepeaterBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "repeaterblock_asItemInstance".} =
  initItemInstance(Item.mRepeater)

proc canBeSilkTouched(self: RepeaterBlock): bool {.impl: "repeaterblock_canBeSilkTouched".} =
  false

proc isLocked(self: RepeaterBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "repeaterblock_isLocked".} =
  Redstone.SIGNAL_NONE < self.getAlternateSignal(a0, a1, a2)

proc animateTick(self: RepeaterBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "repeaterblock_animateTick".} =
  if not self.on:
    return
  let data = a0.getData(a1)
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let face = int(Direction.DIRECTION_FACING[stateGet(dirState, a0.getData(a1))])
  let u1 = a2.genrand_int32()
  let ox = (float32(float64(u1) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32
  let yb = float32(a1.y) + 0.4'f32
  let u2 = a2.genrand_int32()
  let u3 = a2.genrand_int32()
  let u4 = a2.genrand_int32()
  var off = -0.3125'f32
  if (u4 and 0x8000000'u32) != 0:
    off = RepeaterBlock.DELAY_RENDER_OFFSETS[stateGet(self.getBlockState(BlockStateBlockStates(0x22)), data)]
  let level = a0.getLevel2()
  let x = ox + 0.5'f32 + float32(a1.x) + float32(Facing.STEP_X[face]) * off
  let z = (float32(float64(u3) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + 0.5'f32 + float32(a1.z) + float32(Facing.STEP_Z[face]) * off
  let y = (float32(float64(u2) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + yb
  discard level.addParticle(ParticleType(10), Vec3(x: x, y: y, z: z), Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)

proc mayPlace(self: RepeaterBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "repeaterblock_mayPlace".} =
  self.canSurvive(a0, a1)

proc canSurvive(self: RepeaterBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "repeaterblock_canSurvive".} =
  if not a0.canProvideSupport(BlockPos(x: a1.x, y: a1.y - 1, z: a1.z), 1, BlockSupportType(2)):
    return false
  DiodeBlock_canSurvive(self, a0, a1)

proc neighborChanged(self: RepeaterBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "repeaterblock_neighborChanged".} =
  if not self.canSurvive(a0, a1):
    discard self.popResource(a0, a1, initItemInstance(Item.mRepeater))
    discard a0.setBlock(a1, BlockID.AIR, 3)

proc onRemove(self: RepeaterBlock, a0: BlockSource, a1: BlockPos) {.impl: "repeaterblock_onRemove".} =
  Block_onRemove(self, a0, a1)

proc getTurnOnDelay(self: RepeaterBlock, a0: int32): int32 {.impl: "repeaterblock_getTurnOnDelay".} =
  RepeaterBlock.DELAYS[stateGet(self.getBlockState(BlockStateBlockStates(0x22)), a0 and 0xff)] * 2

proc getOnBlock(self: RepeaterBlock): Block {.impl: "repeaterblock_getOnBlock".} =
  Block.mPoweredRepeater

proc getOffBlock(self: RepeaterBlock): Block {.impl: "repeaterblock_getOffBlock".} =
  Block.mUnpoweredRepeater

proc isAlternateInput(self: RepeaterBlock, a0: Block): bool {.impl: "repeaterblock_isAlternateInput".} =
  DiodeBlock.isDiode(a0)

proc onPlace(self: RepeaterBlock, a0: BlockSource, a1: BlockPos) {.impl: "repeaterblock_onPlace".} =
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let face = Direction.DIRECTION_FACING[stateGet(dirState, a0.getData(a1))]
  let system = a0.getDimension2().getCircuitSystem()
  let c = circuitCreate(system, a1, a0, face, RepeaterCapacitor, newRepeaterCapacitor(), 0x4d435252'u64)
  if not c.isNil:
    c.allowAttachments(true)

proc onLoaded(self: RepeaterBlock, a0: BlockSource, a1: BlockPos) {.impl: "repeaterblock_onLoaded".} =
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let face = Direction.DIRECTION_FACING[stateGet(dirState, a0.getData(a1))]
  let system = a0.getDimension2().getCircuitSystem()
  let c = circuitCreate(system, a1, a0, face, RepeaterCapacitor, newRepeaterCapacitor(), 0x4d435252'u64)
  if not c.isNil:
    if self.on:
      c.setStrength(Redstone.SIGNAL_MAX)
    self.updateDelay(a0, a1, false)
    c.allowAttachments(true)

proc shouldConnectToRedstone(self: RepeaterBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "repeaterblock_shouldConnectToRedstone".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0.getData(a1))
  if int32(v) == a2:
    return true
  int32(uint8(Direction.DIRECTION_OPPOSITE[v])) == a2

proc destruct(self: RepeaterBlock) {.impl: "repeaterblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: RepeaterBlock): bool {.impl: "repeaterblock_isInteractiveBlock".} =
  true
