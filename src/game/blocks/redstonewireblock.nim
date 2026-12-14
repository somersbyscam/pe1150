import api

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

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: RedStoneWireBlock, name: string, id: int32) {.impl: "redstonewireblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x1c)))
  Block_setVisualShape(self, Vec3.ZERO, Vec3(x: 1'f32, y: 0.0625'f32, z: 1'f32))
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(6)
  self.thickness = cast[float32](0x3d8f5c29'u32)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getAABB(self: RedStoneWireBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "redstonewireblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  bufferAABB = self.getVisualShape(region, pos, bufferAABB, true)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc canSurvive(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "redstonewireblock_canSurvive".} =
  let below = BlockPos(x: a1.x, y: a1.y - 1, z: a1.z)
  let blk = a0.getBlock(below)
  if a0.canProvideSupport(below, 1, BlockSupportType(0)):
    if a0.canProvideSupport(below, 1, BlockSupportType(1)):
      return true
  blk.isType(Block.mGlowStone) or blk.isType(Block.mUnlitRedStoneLamp) or blk.isType(Block.mLitRedStoneLamp)

proc mayPlace(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos): bool {.impl: "redstonewireblock_mayPlace".} =
  self.canSurvive(a0, a1)

proc onLoaded(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonewireblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    discard circuitCreate(system, a1, a0, 0, TransporterComponent, newTransporterComponent(), 0x43535452'u64)

proc onPlace(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos) {.impl: "redstonewireblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc onRedstoneUpdate(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "redstonewireblock_onRedstoneUpdate".} =
  if not a0.getLevel2().isClientSide():
    let fb = a0.getBlockAndData(a1)
    discard a0.setBlockAndData(a1, fb.id, cast[uint8](a2 and 0xff), 3, nil)

proc neighborChanged(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "redstonewireblock_neighborChanged".} =
  if not a0.getLevel2().isClientSide():
    if not self.canSurvive(a0, a1):
      self.spawnResources(a0, a1, 0, 1.0'f32, 0)
      discard a0.removeBlock(a1)

proc getColor(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos, a2: uint8): int32 {.impl: "redstonewireblock_getColor".} =
  self.getColor(int32(a2))

proc getColor(self: RedStoneWireBlock, a0: int32): int32 {.impl: "redstonewireblock_getColorV2".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x21)), a0 and 0xff)
  let f = float32(v)
  var k = 0.06666667'f32 * f
  let r = if v == 0: 0.3'f32 else: f * 0.040000003'f32 + 0.4'f32
  k = k * k
  var g = 0.7'f32 * k + -0.5'f32
  var b = k * 0.6'f32 + -0.7'f32
  if not (g >= 0'f32):
    g = 0'f32
  if not (b >= 0'f32):
    b = 0'f32
  Color(r: r, g: g, b: b, a: 0'f32).toARGB()

proc getResource(self: RedStoneWireBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "redstonewireblock_getResource".} =
  int32(Item.mRedStone.id)

proc asItemInstance(self: RedStoneWireBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "redstonewireblock_asItemInstance".} =
  initItemInstance(Item.mRedStone)

proc getSilkTouchItemInstance(self: RedStoneWireBlock, a0: uint8): ItemInstance {.impl: "redstonewireblock_getSilkTouchItemInstance".} =
  initItemInstance(Item.mRedStone)

proc animateTick(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstonewireblock_animateTick".} =
  if stateGet(self.getBlockState(BlockStateBlockStates(0x21)), a0.getData(a1)) != 0:
    let u1 = a2.genrand_int32()
    let ox = (float32(float64(u1) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32
    let y = float32(a1.y) + 0.0625'f32
    let u2 = a2.genrand_int32()
    let level = a0.getLevel2()
    let p = Vec3(x: ox + 0.5'f32 + float32(a1.x), y: y,
      z: (float32(float64(u2) * 2.3283064365386963e-10) + -0.5'f32) * 0.2'f32 + 0.5'f32 + float32(a1.z))
    discard level.addParticle(ParticleType(10), p, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)

proc shouldConnectToRedstone(self: RedStoneWireBlock, a0: BlockSource, a1: BlockPos, a2: int32): bool {.impl: "redstonewireblock_shouldConnectToRedstone".} =
  true

proc shouldConnectTo(T: typedesc[RedStoneWireBlock], region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "redstonewireblock_shouldConnectTo".} =
  region.getBlock(pos).shouldConnectToRedstone(region, pos, a2)

proc destruct(self: RedStoneWireBlock) {.impl: "redstonewireblock_destruct".} =
  Block_destruct(self)
