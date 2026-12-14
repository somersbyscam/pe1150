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

proc construct(self: RedstoneTorchBlock, name: string, id: int32, a2: bool) {.impl: "redstonetorchblock_construct".} =
  construct(TorchBlock(self), name, id)
  self.on = a2
  Block_setTicking(self, false)
  self.renderLayer = BlockRenderLayer(9)

proc onRedstoneUpdate(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "redstonetorchblock_onRedstoneUpdate".} =
  if a0.getLevel2().isClientSide():
    return
  let data = a0.getData(a1)
  let cur = a0.getBlockID(a1).value
  let system = a0.getDimension2().getCircuitSystem()
  system.lockGraph = true
  if a2 == 0:
    let unlit = Block.mUnlitRedStoneTorch
    if cur != unlit.blockId.value:
      var c = system.sceneGraph.getComponent(a1, 0x4d435443'u64)
      if c.isNil:
        c = system.sceneGraph.getFromPendingAdd(a1, 0x4d435443'u64)
      if not c.isNil and 0xf < RedstoneTorchCapacitor(c).selfPowerCount:
        a0.getLevel2().playSynchronizedSound(a0, LevelSoundEvent(0x1a), initVec3(a1), -1, EntityType(1), false, false)
      discard a0.setBlockAndData(a1, unlit.blockId, data, 2, nil)
  else:
    let lit = Block.mLitRedStoneTorch
    if cur != lit.blockId.value:
      discard a0.setBlockAndData(a1, lit.blockId, data, 2, nil)
  system.lockGraph = false

proc onLoaded(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonetorchblock_onLoaded".} =
  self.installCircuit(a0, a1, true)

proc installCircuit(self: RedstoneTorchBlock, region: BlockSource, pos: BlockPos, a2: bool) {.impl: "redstonetorchblock_installCircuit".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    if not system[].isAvailableAt(pos):
      let v = stateGet(self.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))
      var dir = 3'u32
      if v != 4:
        dir = 0
      if v - 1 < 3:
        dir = 0x20504'u32 shr ((v * 8 - 8) and 0x1f)
      let face = cast[int8](uint8(dir and 0xff))
      let c = circuitCreate(system, pos, region, face, RedstoneTorchCapacitor, newRedstoneTorchCapacitor(), 0x4d435443'u64)
      if not c.isNil:
        c.setOn(region.getBlockID(pos).value == Block.mLitRedStoneTorch.blockId.value, a2)

proc onPlace(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonetorchblock_onPlace".} =
  self.onLoaded(a0, a1)
  self.installCircuit(a0, a1, false)

proc tick(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstonetorchblock_tick".} =
  discard

proc animateTick(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstonetorchblock_animateTick".} =
  if not self.on:
    return
  let level = a0.getLevel2()
  let st = self.getBlockState(BlockStateBlockStates(0xf))
  let data = a0.getData(a1)
  let fx = (float32(float64(a2.genrand_int32()) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + 0.5'f32 + float32(a1.x)
  var fy = float32(a1.y) + 0.7'f32
  fy = (float32(float64(a2.genrand_int32()) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + fy
  let fz = (float32(float64(a2.genrand_int32()) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + 0.5'f32 + float32(a1.z)
  var p: Vec3
  case stateGet(st, data)
  of 1: p = Vec3(x: fx + -0.27'f32, y: fy + 0.22'f32, z: fz)
  of 2: p = Vec3(x: fx + 0.27'f32, y: fy + 0.22'f32, z: fz)
  of 3: p = Vec3(x: fx, y: fy + 0.22'f32, z: fz + -0.27'f32)
  of 4: p = Vec3(x: fx, y: fy + 0.22'f32, z: fz + 0.27'f32)
  else: p = Vec3(x: fx, y: fy, z: fz)
  discard level.addParticle(ParticleType(10), p, Vec3(x: 0, y: 0, z: 0), 0)

proc getTickDelay(self: RedstoneTorchBlock): int32 {.impl: "redstonetorchblock_getTickDelay".} =
  2

proc shouldConnectToRedstone(self: RedstoneTorchBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "redstonetorchblock_shouldConnectToRedstone".} =
  true

proc asItemInstance(self: RedstoneTorchBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "redstonetorchblock_asItemInstance".} =
  initItemInstance(Block.mLitRedStoneTorch)

proc getSilkTouchItemInstance(self: RedstoneTorchBlock, a0: uint8): ItemInstance {.impl: "redstonetorchblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mLitRedStoneTorch)

proc getResource(self: RedstoneTorchBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "redstonetorchblock_getResource".} =
  int32(Block.mLitRedStoneTorch.blockId.value)

proc destruct(self: RedstoneTorchBlock) {.impl: "redstonetorchblock_destruct".} =
  Block_destruct(self)
