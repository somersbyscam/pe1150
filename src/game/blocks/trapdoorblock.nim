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

proc trapBox(x0, y0, z0, x1, y1, z1: uint32): (Vec3, Vec3) =
  (Vec3(x: cast[float32](x0), y: cast[float32](y0), z: cast[float32](z0)),
    Vec3(x: cast[float32](x1), y: cast[float32](y1), z: cast[float32](z1)))

proc construct(self: TrapDoorBlock, name: string, id: int32, a2: Material) {.impl: "trapdoorblock_construct".} =
  construct(Block(self), name, id, a2)
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(9)
  Block.mTranslucency[id] = cast[float32](0x3f4ccccd'u32)
  self.properties = BlockProperty(0x14000)
  Block_setVisualShape(self, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))

proc getVisualShape(self: TrapDoorBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "trapdoorblock_getVisualShape".} =
  const
    lo = 0x3a03126f'u32
    hi = 0x3f7fdf3b'u32
    thin = 0x3e3ae148'u32
    far = 0x3f5147ae'u32
  var box: (Vec3, Vec3)
  if not self.getBlockState(BlockStateBlockStates(0x1a)).getBool(aux):
    if not self.getBlockState(BlockStateBlockStates(0x28)).getBool(aux):
      box = trapBox(lo, lo, lo, hi, thin, hi)
    else:
      box = trapBox(lo, far, lo, hi, hi, hi)
  else:
    case stateGet(self.getBlockState(BlockStateBlockStates(0xc)), aux)
    of 0: box = trapBox(lo, lo, lo, thin, hi, hi)
    of 1: box = trapBox(far, lo, lo, hi, hi, hi)
    of 2: box = trapBox(lo, lo, lo, hi, hi, thin)
    of 3: box = trapBox(lo, lo, far, hi, hi, hi)
    else: return bufferAABB
  bufferAABB.set(box[0], box[1])
  bufferAABB

proc isOpen(self: TrapDoorBlock, a0: uint8): bool {.impl: "trapdoorblock_isOpen".} =
  self.getBlockState(BlockStateBlockStates(0x1a)).getBool(a0)

proc getDirection(self: TrapDoorBlock, a0: uint8): uint32 {.impl: "trapdoorblock_getDirection".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0)

proc isUpsideDown(self: TrapDoorBlock, a0: uint8): bool {.impl: "trapdoorblock_isUpsideDown".} =
  self.getBlockState(BlockStateBlockStates(0x28)).getBool(a0)

proc toggleOpen(self: TrapDoorBlock, region: BlockSource, entity: Entity, pos: BlockPos) {.impl: "trapdoorblock_toggleOpen".} =
  var fb = region.getBlockAndData(pos)
  let st = self.getBlockState(BlockStateBlockStates(0x1a))
  let open = self.getBlockState(BlockStateBlockStates(0x1a)).getBool(fb.data)
  fb.data = uint8(not st.getMask() and 0xff) and fb.data or uint8((uint32(not open) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff)
  discard region.setBlockAndData(pos, fb, 3, nil)
  var box = initAABB()
  discard self.getAABB(region, pos, box, 0, false, 0)
  for e in region.getEntities(nil, box)[]:
    e.onOnewayCollision(box)
  let level = region.getLevel2()
  let v = initVec3(pos)
  level.broadcastDimensionEvent(region, LevelEvent(0x3eb), Vec3(x: v.x + 0.5'f32, y: v.y + 0.5'f32, z: 0.5'f32 + v.z), 0, nil)

proc use(self: TrapDoorBlock, player: Player, pos: BlockPos): bool {.impl: "trapdoorblock_use".} =
  if self.material != Material.getMaterial(MaterialType(4)):
    self.toggleOpen(player.getRegion(), player, pos)
  true

proc setOpen(self: TrapDoorBlock, region: BlockSource, pos: BlockPos, a2: bool) {.impl: "trapdoorblock_setOpen".} =
  let data = region.getBlockAndData(pos).data
  if self.getBlockState(BlockStateBlockStates(0x1a)).getBool(data) != a2:
    self.toggleOpen(region, nil, pos)

proc getPlacementDataValue(self: TrapDoorBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "trapdoorblock_getPlacementDataValue".} =
  let f = a0.getRotation().y * 0.011111111'f32 + 0.5'f32
  var t = ftoi(f)
  if f < float32(t):
    t = t -% 1
  let quadrant = t and 3
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  var bits = 0'u32
  if quadrant != 1:
    let dir = if quadrant == 0: 3'u32 elif quadrant == 2: 2'u32 else: 1'u32
    bits = dir shl ((dirState.endBit + 1 - dirState.numBits) and 0x1f)
  var upside = true
  if a2 != 0:
    if a2 == 1:
      upside = false
    else:
      upside = not (0.5'f32 >= a3.y)
  let up = self.getBlockState(BlockStateBlockStates(0x28))
  int32((not up.getMask() and bits or (uint32(upside) shl ((up.endBit + 1 - up.numBits) and 0x1f))) and 0xff)

proc asItemInstance(self: TrapDoorBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "trapdoorblock_asItemInstance".} =
  initItemInstance(Block.mBlocks[self.blockId.value])

proc getResourceCount(self: TrapDoorBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "trapdoorblock_getResourceCount".} =
  1

proc getResource(self: TrapDoorBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "trapdoorblock_getResource".} =
  int32(self.blockId.value)

proc isInteractiveBlock(self: TrapDoorBlock): bool {.impl: "trapdoorblock_isInteractiveBlock".} =
  true

proc canBeSilkTouched(self: TrapDoorBlock): bool {.impl: "trapdoorblock_canBeSilkTouched".} =
  false

proc onLoaded(self: TrapDoorBlock, a0: BlockSource, a1: BlockPos) {.impl: "trapdoorblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, a1, a0, 0, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if not c.isNil:
      let open = self.getBlockState(BlockStateBlockStates(0x1a)).getBool(a0.getBlockAndData(a1).data)
      c.setStrength(if open: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_MIN)
      c.unk29 = true
      c.acceptHalfPulse = true

proc onRedstoneUpdate(self: TrapDoorBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "trapdoorblock_onRedstoneUpdate".} =
  if not a3:
    let data = a0.getBlockAndData(a1).data
    if self.getBlockState(BlockStateBlockStates(0x1a)).getBool(data) != (0 < a2):
      self.toggleOpen(a0, nil, a1)

proc onPlace(self: TrapDoorBlock, a0: BlockSource, a1: BlockPos) {.impl: "trapdoorblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc destruct(self: TrapDoorBlock) {.impl: "trapdoorblock_destruct".} =
  Block_destruct(self)
